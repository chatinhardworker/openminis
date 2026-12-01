# BariStore 1.2.3 → Open Minis / Linux ARM64 (experimental port)

**STATUS: SOURCE PORT PROTOTYPE — NOT READY TO INSTALL.**

This independent proof of concept adapts `barismd/BariStore` commit
`25f161c10df1f84af4bd06cad6ae1ff9b06fbf4f` (1.2.3)
to produce a native Linux ARM64 musl executable for Open Minis.

## Goals and invariants

* Do **not** overwrite or modify the installed `baristore` 1.1.2, its signing key, Apple ID session, pairing record, installed-app registry or `baristore-refresh`.
* Build and test in GitHub Actions, not on the user's iPhone.
* New binary is named `baristore-minis12-experimental`.
* New native build needs a separate `BARISTORE_HOME`, never the existing `~/.baristore`.
* Disable the rootshell-specific in-app `update` and `install` actions, so a WASM download cannot overwrite the original executable.
* Adapt the host-native TLS client with rustls and public certificate roots; never turn verification off.
* Translate the terminal's OpenURL marker to Minis's `MinisOpenURL` marker.

## Build

Run GitHub Actions `BariStore 1.2.3 experimental Minis ARM64`.
It downloads only the pinned upstream source revision, copies the three overlays,
runs the Rust test suite, cross-compiles `aarch64-unknown-linux-musl` with Zig,
checks ELF architecture and static linking, then uploads the binary plus SHA256.
The workflow is not a user installation script.

## Gaps before device deployment

1. **Bonjour / pairing**: upstream native test module normally drops mDNS
   multicasts. Port mode sends the packets, but Minis's iSH network and iOS
   entitlements must be verified. An existing pairing record cannot be assumed
   compatible; no automatic migration is attempted.
2. **Local HTTP access**: Minis iSH's loopback is not necessarily accessible
   to Safari or Shortcuts. The app's in-terminal web view path must be tested.
3. **Existing apps**: 1.2.3 in a fresh `BARISTORE_HOME` does not know the
   installed-app list or signing key from 1.1.2. Data migration is **not**
   implemented; do not sign, revoke or refresh production apps using this
   prototype.
4. **iOS Shortcuts lifecycle**: porting the CLI does not fix Open Minis
   ignoring a second `open_terminal` URL while the cover is already shown.
   The app-level issue remains separate.
5. **Runtime / security tests**: TLS to Apple, certificate persistence,
   two-factor login, signing, device pairing, renewal and the final installed
   app profiles require actual device tests.

## Safeguards

The production App Store Minis + BariStore 1.1.2 installation is **untouched**.
The active `baristore-refresh` workflow remains the working fallback.
Do not publish this prototype as a stable or device-tested release.

Original project: https://github.com/barismd/BariStore (MIT).
