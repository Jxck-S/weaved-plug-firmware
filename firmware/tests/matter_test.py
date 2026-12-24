#!/usr/bin/env python3
"""Pairs the emulated plug with python-matter-server and checks that Matter, MQTT, the web API and the button agree."""
import asyncio, json, os, signal, subprocess, sys, threading, time
import aiohttp
KIND = sys.argv[1];  W = '/tmp/mt'; PLUG = 'http://10.99.0.50'; T0 = time.time(); SLOW = 3 if KIND == 'slow' else 1; bad = 0; REAL = 2.4 # seconds the real plug needs to hash 4 MB
def ok(n, c, x=''):
    global bad; bad += not c; print('PASS' if c else 'FAIL', f'[{time.time()-T0:.0f}s] matter {KIND}: {n}', '' if c else str(x)[:400], flush=True); return c
async def until(f, s=15):
    e = time.time() + s * SLOW
    while time.time() < e:
        try:
            if r := await f(): return r
        except Exception as x: until.last = repr(x)
        await asyncio.sleep(.3)
    return False
until.last = ''
class Server:
    def __init__(s, port): s.port, s.n, s.wait, s.attr = port, 0, {}, {}
    async def open(s, http):
        s.ws = await http.ws_connect(f'http://127.0.0.1:{s.port}/ws', max_msg_size=0); await s.ws.receive(); asyncio.create_task(s.read()); await s('start_listening'); return s
    async def read(s):
        async for m in s.ws:
            m = json.loads(m.data)
            if m.get('event') == 'attribute_updated': s.attr[m['data'][1]] = (m['data'][2], time.time())
            elif (f := s.wait.pop(m.get('message_id'), None)) and not f.done(): f.set_result(m)
    async def __call__(s, cmd, _t=150, **args):
        s.n += 1; i = str(s.n); s.wait[i] = asyncio.get_running_loop().create_future(); await s.ws.send_json({'message_id': i, 'command': cmd, 'args': args})
        r = await asyncio.wait_for(s.wait[i], _t)
        if 'error_code' in r: raise RuntimeError(f"{cmd}: {r['error_code']} {r.get('details')}")
        return r['result']
    async def switch(s, node, name): return await s('device_command', node_id=node, endpoint_id=1, cluster_id=6, command_name=name, payload={})
    async def value(s, node, path='1/6/0'):
        r = await s('read_attribute', node_id=node, attribute_path=path); return r[path] if isinstance(r, dict) and path in r else r
async def main():
    jar = aiohttp.CookieJar(unsafe=True); http = aiohttp.ClientSession(cookie_jar=jar)
    async def api(m, p, b=None):
        async with http.request(m, PLUG + '/api' + p, json=b if m != 'GET' else None, timeout=aiohttp.ClientTimeout(total=30 * SLOW)) as r: return await r.json()
    async def login(): return (await api('POST', '/login', {'user': 'admin', 'password': 'testpassword'})).get('ok')
    async def matter(): return await api('GET', '/matter')
    async def relay(): return (await api('GET', '/switch'))['state']
    async def guest(c, t=20):
        p = await asyncio.create_subprocess_exec('mosquitto_sub', '-h', '127.0.0.1', '-t', 't/out', '-C', '1', '-W', str(t * SLOW), stdout=-1); await asyncio.sleep(.4)
        subprocess.run(['mosquitto_pub', '-h', '127.0.0.1', '-t', 't/cmd', '-m', c]); return (await p.communicate())[0].decode().split('\n#END')[0]
    def mqtt(m): subprocess.run(['mosquitto_pub', '-h', '127.0.0.1', '-t', 'weaved_test/set', '-m', m])
    def mstate(): return subprocess.run(['mosquitto_sub', '-h', '127.0.0.1', '-t', 'weaved_test/state', '-C', '1', '-W', '3'], capture_output=True).stdout.decode().strip()
    async def is_(f, v):
        async def g():
            x = f(); return (await x if asyncio.iscoroutine(x) else x) == v
        return await until(g)
    if not ok('plug answers and login works', await until(login, 90), until.last): return
    s = Server(5580)
    if not ok('Matter Server runs', await until(lambda: s.open(http), 60)): return
    if KIND == 'slow': # pause the emulator in small steps until it is as slow as the real plug
        async def speed(): a, b = (await guest('for i in 1 2; do cut -d" " -f1 /proc/uptime; [ $i = 1 ] && dd if=/dev/zero bs=1k count=4096 2>/dev/null | sha256sum >/dev/null; done')).split(); return float(b) - float(a)
        v = min([await speed() for _ in range(3)]); pid = int(subprocess.check_output(['pidof', 'qemu-system-mipsel']).split()[0]); duty = min(1, v / REAL)
        def brake():
            while True: os.kill(pid, signal.SIGCONT); time.sleep(.05 * duty); os.kill(pid, signal.SIGSTOP); time.sleep(.05 * (1 - duty))
        threading.Thread(target=brake, daemon=True).start(); w = []
        for _ in range(4): w.append(await speed()); duty = min(1, duty * w[-1] / REAL)
        print(f'4 MB hash: emulator {v:.2f}s, real plug {REAL}s, slowed to', w); ok('slowed to about the real speed', .6 < w[-1] / REAL < 1.7, w)
    m = await matter(); g = await guest('pidof plug-matter; netstat -lnu'); ok('off by default, nothing running', m['enabled'] is False and m['pairing'] is None and ':5540' not in g and 'Active' in g, (m, g))
    await api('POST', '/matter', {'enabled': True}); m = await until(lambda: ready(), 30) if (ready := lambda: _ready(matter)) else 0
    if not ok('turned on from the web API, ready to pair', m, await matter()): print(await guest('logread | tail -20')); return
    code, qr = m['pairing']['code'], m['pairing']['qr']; ok('has its own pairing code, not the public demo code', code.replace('-', '') != '34970112332' and len(code.replace('-', '')) == 11 and len(qr) == 22 and qr.startswith('MT:'), m['pairing'])
    g = await guest('ip -6 addr show dev wlan0; netstat -lnu'); ll = [x.split()[1].split('/')[0] for x in g.splitlines() if 'inet6 fe80' in x]
    ok('plug has an IPv6 address', ll, g); ok('listens on Matter and mDNS ports', ':5540' in g and ':5353' in g, g)
    ok('IPv6 ping over the Wi-Fi', ll and subprocess.run(['ping', '-6', '-c', '3', '-i', '.3', '-W', '3', ll[0] + '%tap0'], capture_output=True).returncode == 0)
    if KIND == 'secure':
        async def refused(what, **a):
            t = time.time()
            try: await s('commission_on_network', _t=200, **a); ok(what + ' refused', False)
            except (RuntimeError, asyncio.TimeoutError) as e: ok(f'{what} refused ({time.time()-t:.0f}s: {str(e)[:110]})', True)
        await refused('public demo code', setup_pin_code=20202021); await refused('wrong code', setup_pin_code=11223344)
        for p, b in (('/matter', {'enabled': 'yes'}), ('/matter', {})): ok(f'bad setting {b}', 'error' in await api('POST', p, b))
        async with aiohttp.ClientSession() as anon:
            for a, p in (('GET', '/matter'), ('POST', '/matter'), ('POST', '/matter/pair'), ('POST', '/matter/unpair')):
                async with anon.request(a, PLUG + '/api' + p, json={} if a == 'POST' else None) as r: ok(f'{a} {p} needs a login', r.status == 401, r.status)
        ok('settings file is private', '-rw-------' in await guest('ls -l /etc/plug/matter.conf')); ok('still running after wrong codes', (await matter())['running']); 
        m = await matter(); ok('still open for the right code', m['pairing'], m)
        pin = int((await guest("sed -n \"s/^PASSCODE='\\(.*\\)'/\\1/p\" /etc/plug/matter.conf")).strip()); r = await s('commission_on_network', setup_pin_code=pin); ok('the same request with the right code pairs', r['node_id'], r); return await finish(s, http, guest, matter)
    t = time.time()
    try: node = (await s('commission_with_code', code=qr, network_only=True))['node_id']; ok(f'paired with the QR code ({time.time()-t:.0f}s)', True)
    except Exception as e: ok('paired with the QR code', False, e); print(await guest('logread | tail -20; free')); return
    m = await until(lambda: _is(matter, lambda m: m['controllers'] == 1 and not m['pairing'])); ok('web API shows one controller, pairing closed', m, await matter())
    async def alive(want=True): return await s('ping_node', node_id=node) and await s.value(node) is want
    if KIND == 'share':
        await s.switch(node, 'On'); await share(s, http, api, login, matter, relay, guest, is_, node, code, alive); return await finish(s, http, guest, matter)
    async def both(cmd, want):
        t = time.time(); await s.switch(node, cmd); r = await is_(relay, want); ok(f'Matter {cmd}: relay {want} ({time.time()-t:.1f}s)', r); ok(f'MQTT follows: {want}', await is_(mstate, want.upper()), mstate())
    await both('On', 'on'); await both('Off', 'off'); await both('Toggle', 'on')
    async def follows(what, act, want):
        s.attr.pop('1/6/0', None); t = time.time(); await act() if asyncio.iscoroutinefunction(act) else act()
        async def seen(): return '1/6/0' in s.attr and s.attr['1/6/0'][0] is want
        r = await until(seen); ok(f'{what}: controller told {want}' + (f' ({s.attr["1/6/0"][1]-t:.1f}s)' if r else ''), r, s.attr)
    async def web(): await api('POST', '/switch', {'state': 'off'})
    async def button(): await guest('ACTION=released SEEN=0 sh /etc/rc.button/reset')
    await follows('web switch', web, False); await follows('MQTT command', lambda: mqtt('ON'), True); await follows('button', button, False)
    ls = 'cd /etc/plug/matter && for f in *; do echo $f $(date -r $f +%s); done'; before = await guest(ls)
    for i in range(20): await s.switch(node, 'On' if i % 2 == 0 else 'Off')
    await s.switch(node, 'On'); ok('21 quick commands: all agree', await is_(relay, 'on') and await is_(mstate, 'ON') and await s.value(node) is True, (await relay(), mstate())); await asyncio.sleep(5); after = await guest(ls)
    ok('switching writes nothing to the Matter files', before and before == after, before + ' / ' + after)
    old = await guest('pidof plug-matter; kill -9 $(pidof plug-matter)'); ok('crash: comes back, relay stays on, still paired', await until(alive, 60) and await relay() == 'on' and old.strip() != (await guest('pidof plug-matter')).strip())
    try: await guest('/etc/init.d/plug-net restart', 5)
    except Exception: pass
    await asyncio.sleep(5); ok('Wi-Fi restart: controllable again', await until(alive, 90)); await s.switch(node, 'Off'); ok('and switches', await is_(relay, 'off')); await s.switch(node, 'On')
    g = await guest('sysupgrade -l'); ok('settings and pairing are kept in updates', '/etc/plug/matter.conf' in g and '/etc/plug/matter/' in g, g)
    await finish(s, http, guest, matter)
async def share(s, http, api, login, matter, relay, guest, is_, node, code, alive):
    await asyncio.sleep(7); subprocess.run(['mosquitto_pub', '-h', '127.0.0.1', '-t', 't/cmd', '-m', 'tar -C / -cf /dev/sdd etc/plug; sync; reboot']); await asyncio.sleep(10); ok('plug restart: web back', await until(login, 120)); ok('plug restart: relay on again', await relay() == 'on'); ok('plug restart: still paired', await until(alive, 90), await guest('date; ls -la /etc/plug /etc/plug/matter; cat /tmp/plug-matter.status; pidof plug-matter; ip -6 addr; logread | tail -20'))
    await api('POST', '/matter', {'enabled': False}); await asyncio.sleep(3); g = await guest('pidof plug-matter; netstat -lnu'); ok('turned off: stopped, relay untouched', ':5540' not in g and 'Active' in g and await relay() == 'on', g)
    await api('POST', '/matter', {'enabled': True}); ok('turned on again: still paired', await until(alive, 60))
    s2 = Server(5581); await until(lambda: s2.open(http), 30); w = await s('open_commissioning_window', node_id=node)
    try: n2 = (await s2('commission_with_code', code=w['setup_manual_code'], network_only=True))['node_id']; ok('shared with a second controller', True)
    except Exception as e: ok('shared with a second controller', False, (w, e)); return
    ok('web API shows two', await until(lambda: _is(matter, lambda m: m['controllers'] == 2))); await s2.switch(n2, 'Off'); ok('second controller switches, first one hears it', await is_(relay, 'off') and await until(lambda: _is(lambda: s.value(node), lambda v: v is False)))
    await s2('remove_node', node_id=n2); ok('second one removed, first one stays', await until(lambda: _is(matter, lambda m: m['controllers'] == 1)) and await s.value(node) is False)
    await s('remove_node', node_id=node); ok('last one removed', await until(lambda: _is(matter, lambda m: m['controllers'] == 0)), await matter())
    if not (await matter())['pairing']: print('note: pairing has to be reopened'); await api('POST', '/matter/pair', {})
    ok('ready to pair again', await until(lambda: _ready(matter), 30), await matter())
    try: node = (await s('commission_with_code', code=code, network_only=True))['node_id']; ok('paired again, with the typed code', True)
    except Exception as e: ok('paired again, with the typed code', False, e); return
    await api('POST', '/matter/unpair', {}); await asyncio.sleep(4); m = await until(lambda: _ready(matter), 30); ok('unpair on the plug: ready, with a new code', m and m['pairing']['code'] != code and m['controllers'] == 0, m)
async def _ready(matter): m = await matter(); return m if m['running'] and m['pairing'] else None
async def _is(f, t): r = await f(); return (r if not isinstance(r, bool) else True) if t(r) else None
async def finish(s, http, guest, matter):
    print(await guest("grep -E 'MemTotal|MemAvail' /proc/meminfo; grep -E 'VmRSS|RssAnon' /proc/$(pidof plug-matter)/status")); g = await guest('dmesg | grep -ciE "out of memory|oom-kill"'); ok('never ran out of memory', g.strip() == '0', g); await http.close()
try: asyncio.run(asyncio.wait_for(main(), 560))
except Exception as e: ok('test finished', False, repr(e))
print('done', KIND, 'failed:', bad); os._exit(0)
