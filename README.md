# Spooky Labs Homebrew tap

[![Homebrew checks](https://github.com/Spooky-Labs/homebrew-tap/actions/workflows/tap.yml/badge.svg?branch=main)](https://github.com/Spooky-Labs/homebrew-tap/actions/workflows/tap.yml)
[![Latest Spooktacular release](https://img.shields.io/github/v/release/Spooky-Labs/spooktacular?color=006b53&style=flat)](https://github.com/Spooky-Labs/spooktacular/releases/latest)
[![MIT license](https://img.shields.io/github/license/Spooky-Labs/homebrew-tap?color=006b53&style=flat)](LICENSE)

[Spooky Labs](https://spookylabs.ai/) maintains this [third-party Homebrew tap](https://docs.brew.sh/Taps) for our macOS software.

[![Spooktacular · macOS VMs on Apple Silicon](assets/banner.svg)](https://spooktacular.io/)

[Spooktacular](https://github.com/Spooky-Labs/spooktacular) runs macOS virtual machines in the background. Manage them from Terminal or an SSH session to the host Mac.

<!-- distribution -->
## Install Spooktacular

You need Apple silicon, macOS 27 or later, current Homebrew and administrator access.
Run Homebrew as the user who will manage the VMs. Homebrew uses `sudo` for the signed installer
and service setup. If Terminal prompts for `Password:`, enter your Mac login password. You can
run `sudo -v` first to authenticate before the download. Run `brew` and `spook` without `sudo`.

On a standard AWS macOS AMI, `ec2-user` has passwordless sudo. See [Deploy on AWS EC2 Mac](https://spooktacular.io/docs/documentation/spooktacular/aws/).

```sh
brew install --cask spooky-labs/tap/spooktacular
spook service status
spook doctor
```

Stop all guests before upgrading or removing the software. Uninstall keeps your VM library and original operator.

```sh
brew upgrade --cask spooktacular
brew uninstall --cask spooktacular
```
<!-- distribution -->

## Retry after a Homebrew 7 failure

Starting with 0.4.2, the signed installer verifies the installed app and CLI before restoring the service. If Homebrew reported a failed 0.4.1 postflight, stop all guests, run `brew update` and check `brew list --cask --versions spooktacular`. Upgrade if listed. Otherwise use the install command above, even if the old package left `spook` on disk. Keep the package receipt, VM library and operator record in place.

## Shell completion

Homebrew installs Bash and Zsh completions. In Fish, enable completion for the current session with `spook --generate-completion-script fish | source`. For persistent completion, run these commands in Fish after installing or upgrading. They write only to your own Fish configuration.

```fish
mkdir -p "$__fish_config_dir/completions"
spook --generate-completion-script fish > "$__fish_config_dir/completions/spook.fish"
```

## How releases are checked

The tap checks the latest stable GitHub release for a macOS installer. Before publishing a cask, it compares the download with GitHub’s SHA-256 digest and the release checksum, verifies the Spooky Labs signing team and Apple notarization, and checks the package contents. For CI builds from v0.4.4 onward, it also verifies the downloaded installer against the GitHub attestation bundle, release workflow, tag and commit. Explicitly labeled local builds require a matching installer digest on an annotated release tag instead. Each published cask pins a specific version and SHA-256.

Homebrew handles the download and invokes the macOS installer. Administrator approval is required. The background service runs as an unprivileged account.

## Help and feedback

- [Report a Homebrew issue](https://github.com/Spooky-Labs/homebrew-tap/issues/new/choose) for download and packaging problems.
- [Visit the application repository](https://github.com/Spooky-Labs/spooktacular) for CLI usage, networking and guest configuration.
- [Report a vulnerability privately](SECURITY.md) or [contribute to the tap](CONTRIBUTING.md).

[MIT license](LICENSE) · [Spooky Labs Inc.](https://spookylabs.ai/)

Made with 🌲🌲🌲 in Cascadia
