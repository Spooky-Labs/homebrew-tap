cask "spooktacular" do
  version "0.11.1"
  sha256 "4e7e80aff3cc442463dcfc89d2e52d57bbd83ebaa009f58887e7a113ad4e38d5"

  url "https://github.com/Spooky-Labs/spooktacular/releases/download/v#{version}/Spooktacular-#{version}-macos-arm64.pkg"
  name "Spooktacular"
  desc "Create and run virtual machines from the command line"
  homepage "https://spooktacular.io/"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on arch: :arm64
  depends_on macos: :golden_gate

  pkg "Spooktacular-#{version}-macos-arm64.pkg"

  generate_completions_from_executable "/usr/local/bin/spook", "--generate-completion-script", shells: [:bash, :zsh]

  postflight_steps do
    run "/bin/bash", args: ["/Applications/Spooktacular.app/Contents/Resources/service-control", "configure"], sudo: true
  end

  uninstall early_script: {
              executable:   "/usr/bin/codesign",
              args:         ["--verify", "--strict", "--deep", '-R=anchor apple generic and certificate leaf[subject.OU] = "4AM5US9G8B" and identifier "com.spooktacular.app"', "/Applications/Spooktacular.app"],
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
    Homebrew uses sudo to install the system service. On first install,
    the service runs as the Mac user who ran Homebrew.

    Check the installation as that user, without sudo.
      spook service status
      spook doctor

    Stop all VMs before upgrading or uninstalling.
    Uninstall keeps your VM library and its original operator settings.
  EOS
end
