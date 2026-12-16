# Spooky Labs Homebrew tap

[![Homebrew checks](https://github.com/Spooky-Labs/homebrew-tap/actions/workflows/tap.yml/badge.svg?branch=main)](https://github.com/Spooky-Labs/homebrew-tap/actions/workflows/tap.yml)
[![Latest Spooktacular release](https://img.shields.io/github/v/release/Spooky-Labs/spooktacular?color=006b53&style=flat)](https://github.com/Spooky-Labs/spooktacular/releases/latest)
[![MIT license](https://img.shields.io/github/license/Spooky-Labs/homebrew-tap?color=006b53&style=flat)](LICENSE)

[Spooky Labs](https://spookylabs.ai/) maintains this [third-party Homebrew tap](https://docs.brew.sh/Taps) for our macOS software.

[![Spooktacular · macOS VMs on Apple Silicon](assets/banner.svg)](https://spooky-labs.github.io/spooktacular/)

[Spooktacular](https://github.com/Spooky-Labs/spooktacular) runs macOS virtual machines in the background. Manage them from Terminal or an SSH session to the host Mac.

<!-- distribution -->
## Availability

The Homebrew cask is awaiting its first signed installer package. For now, follow the [current installation guide](https://github.com/Spooky-Labs/spooktacular#-install) and download the [notarized release](https://github.com/Spooky-Labs/spooktacular/releases/latest).
<!-- distribution -->

## How releases are checked

The tap checks the latest stable GitHub release for a macOS installer. Before publishing a cask, it compares the download with GitHub’s SHA-256 digest and the release checksum, verifies the Spooky Labs signing team and Apple notarization, and checks the package contents. Each published cask pins a specific version and SHA-256.

Homebrew handles the download and invokes the macOS installer. Administrator approval is required. The background service runs as an unprivileged account.

## Help and feedback

- [Report a Homebrew issue](https://github.com/Spooky-Labs/homebrew-tap/issues/new/choose) for download and packaging problems.
- [Visit the application repository](https://github.com/Spooky-Labs/spooktacular) for CLI usage, networking and guest configuration.
- [Report a vulnerability privately](SECURITY.md) or [contribute to the tap](CONTRIBUTING.md).

[MIT license](LICENSE) · [Spooky Labs Inc.](https://spookylabs.ai/)

Made with 🌲🌲🌲 in Cascadia
