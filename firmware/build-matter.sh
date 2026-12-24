#!/bin/bash
# build-matter.sh: compile matter/ for the plug's chip. Needs rustup on this computer; the linker comes from the OpenWrt SDK in Docker.
# Result: out/matter/plug-matter, which build.sh puts in the image.
set -euo pipefail
cd "$(dirname "$0")"; VOL=${VOL:-weavedfw}; TC=${RUST_NIGHTLY:-}; T=$PWD/out/matter; mkdir -p "$T"
H=1a2c4797e D=nightly-2026-10-22 # the compiler this was tested with
[ -n "$TC" ] || { for TC in "$D" nightly ''; do [ -n "$TC" ] && rustup run "$TC" rustc --version 2>/dev/null | grep -q $H && break; done; }
[ -n "$TC" ] || { TC=$D; rustup toolchain install $D --profile minimal; }
rustup component add rust-src --toolchain "$TC" 2>/dev/null
R=$(rustc "+$TC" --print sysroot)
cat > "$T/plug-gcc" <<L # the name must end in gcc: Rust guesses the kind of linker from it
#!/bin/sh
exec docker run --rm --platform linux/amd64 -v "$VOL":/w:ro -v "$T":"$T" -v "$R":"$R":ro -e STAGING_DIR=/w/sdk/staging_dir plugbuild /w/sdk/staging_dir/toolchain-mipsel_24kc_gcc-14.3.0_musl/bin/mipsel-openwrt-linux-musl-gcc "\$@"
L
chmod +x "$T/plug-gcc"
export TMPDIR=$T CARGO_TARGET_DIR=$T/target CARGO_TARGET_MIPSEL_UNKNOWN_LINUX_MUSL_LINKER=$T/plug-gcc
export RUSTFLAGS="-C target-cpu=mips32r2 -C target-feature=-crt-static -C link-self-contained=no -Zunstable-options -Cpanic=immediate-abort -Zlocation-detail=none -Zfmt-debug=none"
cd matter; cargo "+$TC" build --locked -Z build-std=std,panic_abort -Z build-std-features=optimize_for_size --target mipsel-unknown-linux-musl --release
cp "$T/target/mipsel-unknown-linux-musl/release/plug-matter" "$T/plug-matter"; ls -l "$T/plug-matter"
