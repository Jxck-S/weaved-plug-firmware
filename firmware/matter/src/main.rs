// plug-matter: shows the plug's relay as a Matter "On/Off Plug-in Unit" over the Wi-Fi the plug has already joined.
// The relay itself is the only truth: MQTT, the web page, the button and Matter all read and write the same file.
use core::cell::Cell;
use core::pin::pin;
use std::fs;
use std::io::Write;
use std::path::PathBuf;

use embassy_time::{Duration, Timer};
use rand::{rngs::StdRng, Rng};
use rs_matter::basic_info::BasicInfoConfig;
use rs_matter::crypto::{default_crypto, Crypto};
use rs_matter::dm::clusters::app::on_off::{
    self, EffectVariantEnum, NoLevelControl, OnOffHooks, OutOfBandMessage,
};
use rs_matter::dm::clusters::app::on_off::test::TestOnOffDeviceLogic;
use rs_matter::dm::clusters::desc::{self, ClusterHandler as _};
use rs_matter::dm::devices::test::{DAC_PRIVKEY, TEST_DEV_ATT, TEST_DEV_DET};
use rs_matter::dm::devices::DEV_TYPE_ON_OFF_PLUG_IN_UNIT;
use rs_matter::dm::endpoints::ROOT_ENDPOINT_ID;
use rs_matter::dm::networks::eth::EthNetwork;
use rs_matter::dm::networks::SysNetifs;
use rs_matter::dm::{Async, Cluster, DataModel, Dataver, EmptyHandler, Endpoint, Node};
use rs_matter::error::Error;
use rs_matter::pairing::qr::{no_optional_data, CommFlowType, NoOptionalData, QrPayload};
use rs_matter::pairing::{DiscoveryCapabilities, Spake2pVerifierPassword, Spake2pVerifierPasswordRef};
use rs_matter::persist::{KvBlobStore, PersistError, VENDOR_KEYS_START};
use rs_matter::stack::eth::PreexistingEthernet;
use rs_matter::stack::net::std::StdNetStack;
use rs_matter::stack::MatterStack;
use rs_matter::transport::network::mdns::builtin::BuiltinMdns;
use rs_matter::utils::init::InitMaybeUninit;
use rs_matter::{clusters, devices, root_endpoint, BasicCommData, DevCommData};
use static_cell::StaticCell;

const CONF: &str = "/etc/plug/matter.conf";
const STORE: &str = "/etc/plug/matter";
const STATUS: &str = "/tmp/plug-matter.status";
const POLL_MS: u64 = 500;

type Stack = MatterStack<'static, { 32 * 1024 }, EthNetwork<'static>>;
static STACK: StaticCell<Stack> = StaticCell::new();

fn die(why: &str) -> ! {
    eprintln!("plug-matter: {why}");
    std::process::exit(1)
}
fn leak(s: String) -> &'static str {
    Box::leak(s.into_boxed_str())
}
/// NAME=value or NAME='value' from a settings file
fn setting(file: &str, name: &str) -> Option<String> {
    let text = fs::read_to_string(file).ok()?;
    let v = text.lines().find_map(|l| l.strip_prefix(name)?.strip_prefix('='))?;
    Some(v.trim().trim_matches('\'').to_string())
}
/// Write beside, flush, then rename, so a power cut leaves the old or the new file, never half of one.
fn write_safely(path: &PathBuf, data: &[u8]) -> std::io::Result<()> {
    let tmp = path.with_extension("new");
    let mut f = fs::File::create(&tmp)?;
    f.write_all(data)?;
    f.sync_all()?;
    fs::rename(tmp, path)
}

/// Pairings are kept in flash. The library's copy of the on/off state is not: plug-mqtt already saves the relay.
struct Store(PathBuf);
impl Store {
    fn path(&self, key: u16) -> PathBuf {
        self.0.join(format!("k_{key:04x}"))
    }
}
impl KvBlobStore for Store {
    fn load<'a>(&mut self, key: u16, buf: &'a mut [u8]) -> Result<Option<&'a [u8]>, PersistError> {
        if key >= VENDOR_KEYS_START {
            return Ok(None);
        }
        match fs::read(self.path(key)) {
            Ok(d) if d.len() <= buf.len() => {
                buf[..d.len()].copy_from_slice(&d);
                Ok(Some(&buf[..d.len()]))
            }
            Ok(_) => die("a saved Matter file is too large"),
            Err(e) if e.kind() == std::io::ErrorKind::NotFound => Ok(None),
            Err(e) => Err(e.into()),
        }
    }
    fn store(&mut self, key: u16, data: &[u8], _: &mut [u8]) -> Result<(), PersistError> {
        let path = self.path(key);
        if key >= VENDOR_KEYS_START || fs::read(&path).is_ok_and(|old| old == data) {
            return Ok(()); // nothing new, so spare the flash
        }
        Ok(write_safely(&path, data)?)
    }
    fn remove(&mut self, key: u16, _: &mut [u8]) -> Result<(), PersistError> {
        match fs::remove_file(self.path(key)) {
            Err(e) if e.kind() != std::io::ErrorKind::NotFound => Err(e.into()),
            _ => Ok(()),
        }
    }
}

struct Relay {
    relay: String,
    led: String,
    /// false until the real relay state has been read; the library's start-up "restore" is ignored before that
    ready: Cell<bool>,
    stack: &'static Stack,
    codes: String,
}
impl Relay {
    fn read(&self) -> Option<bool> {
        fs::read_to_string(&self.relay).ok().map(|v| v.trim() != "0")
    }
    fn status(&self) -> String {
        let m = self.stack.matter();
        let n = m.with_state(|s| s.fabrics.iter().count());
        let open = m.comm_window_state().is_open();
        format!("{{\"open\":{open},\"controllers\":{n},{}}}\n", self.codes)
    }
}
impl OnOffHooks for Relay {
    const CLUSTER: Cluster<'static> = TestOnOffDeviceLogic::CLUSTER;

    fn set_on_off(&self, on: bool) {
        if self.ready.get() {
            let v = if on { "1\n" } else { "0\n" };
            let _ = fs::write(&self.relay, v);
            let _ = fs::write(&self.led, v);
        }
    }
    async fn handle_off_with_effect(&self, _: EffectVariantEnum) {}
    async fn run<F: Fn(OutOfBandMessage)>(&self, notify: F) {
        let (mut last, mut shown) = (None, String::new());
        loop {
            let now = self.read();
            if let Some(on) = now.filter(|_| now != last) {
                self.ready.set(true);
                notify(OutOfBandMessage::Update(on));
            }
            last = now;
            let s = self.status();
            if s != shown && write_safely(&STATUS.into(), s.as_bytes()).is_ok() {
                shown = s;
            }
            Timer::after(Duration::from_millis(POLL_MS)).await;
        }
    }
}

fn main() -> Result<(), Error> {
    // If memory runs out, this goes first, not the Wi-Fi or the switch.
    let _ = fs::write("/proc/self/oom_score_adj", "500");
    let num = |n: &str| setting(CONF, n).and_then(|v| v.parse::<u32>().ok());
    let (Some(pass), Some(disc)) = (num("PASSCODE"), num("DISCRIMINATOR")) else {
        die("no pairing code in the settings")
    };
    if !(1..=99999998).contains(&pass) || disc > 4095 {
        die("the pairing code is not valid")
    }
    let version = fs::read_to_string("/etc/plug/version").unwrap_or_default().trim().to_string();
    let number = version.split(['.', '-']).take(3).fold(0, |n, p| n * 100 + p.parse::<u32>().unwrap_or(0));
    let name = setting("/etc/plug/mqtt.conf", "DEV_NAME").filter(|n| !n.is_empty() && n.len() <= 32);
    let info: &'static BasicInfoConfig = Box::leak(Box::new(BasicInfoConfig {
        // The test vendor and product numbers have to stay: they belong to the test certificate.
        vendor_name: "Weaved",
        product_name: leak(name.clone().unwrap_or("Weaved Plug".into())),
        device_name: leak(name.unwrap_or("Weaved Plug".into())),
        serial_no: leak(setting(CONF, "SERIAL").unwrap_or("0".into())),
        hw_ver_str: "RT5350",
        sw_ver: number.max(1),
        sw_ver_str: leak(if version.is_empty() { "0".into() } else { version }),
        ..TEST_DEV_DET
    }));
    let comm = BasicCommData {
        password: Spake2pVerifierPassword::new_from_ref(Spake2pVerifierPasswordRef::new(&pass.to_le_bytes())),
        discriminator: disc as u16,
    };
    let mut buf = [0; 256];
    let qr: QrPayload<'_, NoOptionalData> = QrPayload::new(
        DiscoveryCapabilities::IP, CommFlowType::Standard, comm.clone(), info.vid, info.pid, "", no_optional_data as _,
    );
    let codes = format!("\"qr\":\"{}\",\"code\":\"{}\"", qr.as_str(&mut buf)?.0, comm.compute_pretty_pairing_code());

    if fs::create_dir_all(STORE).is_err() {
        die("cannot create the pairing folder")
    }
    let stack: &'static Stack =
        STACK.uninit().init_with(MatterStack::init(info, DevCommData::Passcode(comm), &TEST_DEV_ATT));
    let crypto = default_crypto(rand::make_rng::<StdRng>(), DAC_PRIVKEY);
    let mut rand = crypto.rand()?;
    // Unpaired: this also opens the pairing window. It closes by itself; starting again reopens it.
    futures_lite::future::block_on(stack.startup(&crypto, Store(STORE.into())))?;
    let path = |n: &str, d: &str| setting("/etc/plug/test.conf", n).unwrap_or(d.into());
    let relay = Relay {
        relay: path("RELAY", "/sys/class/leds/relay/brightness"),
        led: path("LED_POWER", "/sys/class/leds/blue:power/brightness"),
        ready: Cell::new(false),
        stack,
        codes,
    };
    let on_off = on_off::OnOffHandler::<_, NoLevelControl>::new(Dataver::new_rand(&mut rand), 1, VENDOR_KEYS_START, relay);
    on_off.init(None);
    let run = pin!(stack.run_eth(
        PreexistingEthernet::new(StdNetStack::new(), SysNetifs, &(), BuiltinMdns::new()),
        &crypto,
        model(stack, rand, &on_off),
        stack.kv(Store(STORE.into())),
        (),
    ));
    futures_lite::future::block_on(run)
}

const NODE: Node<'static> = Node {
    endpoints: &[
        root_endpoint!(eth),
        Endpoint::new(1, devices!(DEV_TYPE_ON_OFF_PLUG_IN_UNIT), clusters!(desc::DescHandler::CLUSTER, Relay::CLUSTER)),
    ],
};

fn model<'a>(
    stack: &'a Stack,
    mut rand: impl Rng + Copy,
    on_off: &'a on_off::OnOffHandler<'a, Relay, NoLevelControl>,
) -> impl DataModel + 'a {
    (
        NODE,
        EmptyHandler
            .chain(|e, _| e == ROOT_ENDPOINT_ID, Async(MatterStack::<0, EthNetwork>::root_handler(stack.matter(), &(), rand)))
            .chain(
                |e, c| e == 1 && c == desc::DescHandler::CLUSTER.id,
                Async(desc::DescHandler::new(Dataver::new_rand(&mut rand)).adapt()),
            )
            .chain(|e, c| e == 1 && c == Relay::CLUSTER.id, Async(on_off::HandlerAdaptor(on_off))),
    )
}
