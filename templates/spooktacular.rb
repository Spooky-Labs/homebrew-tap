cask "spooktacular" do
  version "__VERSION__"
  sha256 "__SHA256__"

  url "https://github.com/Spooky-Labs/spooktacular/releases/download/v#{version}/Spooktacular-#{version}-macos-arm64.pkg"
  name "Spooktacular"
  desc "Manage background macOS and Linux virtual machines on Apple silicon"
  homepage "https://spooky-labs.github.io/spooktacular/"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on arch: :arm64
  depends_on macos: :golden_gate

  pkg "Spooktacular-#{version}-macos-arm64.pkg"

  generate_completions_from_executable "/usr/local/bin/spook", "--generate-completion-script", shells: [:bash, :zsh]

  postflight_steps do
    run "/usr/bin/codesign", args: ["--verify", "--strict", "--deep", '__REQUIREMENT__', "/Applications/Spooktacular.app"]
    run "/bin/bash", args: ["/Applications/Spooktacular.app/Contents/Resources/service-control", "configure"], sudo: true
  end

  uninstall early_script: {
              executable:   "/usr/bin/codesign",
              args:         ["--verify", "--strict", "--deep", '__REQUIREMENT__', "/Applications/Spooktacular.app"],
              must_succeed: true,
            },
            script:       {
              executable:   "/bin/bash",
              args:         ["/Applications/Spooktacular.app/Contents/Resources/service-control", "detach"],
              sudo:         true,
              must_succeed: true,
            },
            pkgutil:      "com.spooktacular.app.pkg"

  # VM disks and the operator record are intentionally outside the receipt.
  caveats <<~EOS
    Fish users can run `spook --generate-completion-script fish | source` in Fish.
    Run `spook service status` as the installing user and `man spook` for help.
    Before upgrading or uninstalling, shut down all guests and finish pending work.
    Uninstall preserves your VM library and original operator account.
  EOS
end
