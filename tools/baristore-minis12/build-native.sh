#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO="https://github.com/barismd/BariStore.git"
REV="25f161c10df1f84af4bd06cad6ae1ff9b06fbf4f"
OUTPUT_DIR="${OUTPUT_DIR:-$ROOT/output}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$OUTPUT_DIR"
git clone -q --filter=blob:none "$REPO" "$WORK/BariStore"
cd "$WORK/BariStore"
git checkout --detach -q "$REV"
test "$(git rev-parse HEAD)" = "$REV"

# A dedicated overlay, no changes to user's installed BariStore 1.1.2.
cp "$ROOT/overlays/native.rs" src/rootshell/native.rs
cp "$ROOT/overlays/osc.rs" src/rootshell/osc.rs
cp "$ROOT/overlays/main.rs" src/main.rs

python3 - <<'PY'
from pathlib import Path
p = Path("Cargo.toml")
raw = p.read_text()
assert "[features]" not in raw and "minis-native" not in raw
raw += """
[features]
minis-native = []

[target.'cfg(not(target_arch = "wasm32"))'.dependencies]
rustls = { version = "0.23", default-features = false, features = ["std", "ring", "tls12"] }
webpki-roots = "1"
"""
p.write_text(raw)
PY

cargo test --features minis-native

if ! command -v zig >/dev/null 2>&1; then
    echo "Zig required for statically linked aarch64-musl; install ziglang" >&2
    exit 1
fi
ZIG_BIN="$(command -v zig)"
export ZIG_BIN
cat > "$WORK/zigcc" <<'SH'
#!/bin/sh
for a in "$@"; do shift; case "$a" in --target=*) ;; *) set -- "$@" "$a" ;; esac; done
exec "$ZIG_BIN" cc -target aarch64-linux-musl "$@"
SH
cat > "$WORK/zigar" <<'SH'
#!/bin/sh
exec "$ZIG_BIN" ar "$@"
SH
chmod +x "$WORK/zigcc" "$WORK/zigar"
export CC_aarch64_unknown_linux_musl="$WORK/zigcc"
export AR_aarch64_unknown_linux_musl="$WORK/zigar"
export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_MUSL_LINKER="$WORK/zigcc"
rustup target add aarch64-unknown-linux-musl
cargo build --release --target aarch64-unknown-linux-musl --features minis-native

BIN="target/aarch64-unknown-linux-musl/release/baristore"
file "$BIN"
file "$BIN" | grep -Eq 'ARM aarch64|ARM64|AArch64'
# No dynamic interpreter allowed on Minis/Alpine.
if readelf -l "$BIN" | grep -q INTERP; then
    echo "Build is dynamically linked, refusing release" >&2
    exit 1
fi
install -m 0755 "$BIN" "$OUTPUT_DIR/baristore-minis12-experimental"
sha256sum "$OUTPUT_DIR/baristore-minis12-experimental" > "$OUTPUT_DIR/SHA256SUMS"
printf '%s\n' "$REV" > "$OUTPUT_DIR/UPSTREAM_COMMIT"
echo "Experimental ARM64 binary built; device TLS, mDNS and pairing remain UNVERIFIED."
