# Contributing to the tap

Edit `templates/spooktacular.rb` for packaging changes. The release workflow generates `Casks/spooktacular.rb` only after it verifies the installer. If a cask already exists, update it to match the template while preserving its version and digest.

Run the checks on a Mac with the current Homebrew release.

```sh
ruby -c scripts/sync.rb
ruby scripts/check.rb
ruby scripts/test-provenance.rb
```

The check loads a temporary candidate with Homebrew's Ruby DSL. It does not install a package or run its hooks. Before the first package is available it uses a local version and checksum fixture.

For integration testing, use a disposable Apple silicon Mac with macOS 27 or later. Check installation, SSH-only operator selection, an upgrade with a stopped guest, refusal with an active or paused guest, and uninstall followed by reinstall. Confirm that guest storage and operator selection survive. Never test against production VMs.

## Release maintenance

The scheduled and manual Homebrew workflow runs from main. It checks public release metadata every six hours. The workflow needs write access only to this repository. No Apple credentials are used here. A maintainer can run it manually after a release or retry a failed check.

To verify the current release again without changing the cask, run `ruby scripts/sync.rb --verify-only` with a current GitHub CLI and the macOS signing tools. The check downloads the package to temporary storage and inspects it without installing it.

A changed checksum on the same version, failed signature verification or a downgrade stops the update. Investigate the release before retrying. Never skip checksum or Gatekeeper checks to publish a cask.

Follow the [code of conduct](CODE_OF_CONDUCT.md) and [security policy](SECURITY.md).
