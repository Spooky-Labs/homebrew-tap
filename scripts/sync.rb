# frozen_string_literal: true

require "digest"
require "json"
require "open3"
require "tmpdir"
require "fileutils"
require_relative "render"
require_relative "provenance"

abort "Usage: sync.rb [--verify-only]" unless ARGV.empty? || ARGV == ["--verify-only"]
verify_only = !ARGV.empty?

REPO = "Spooky-Labs/spooktacular"
TEAM = "4AM5US9G8B"
CASK = "Casks/spooktacular.rb"
MARKER = "<!-- distribution -->"

def capture(*cmd)
  stdout, stderr, status = Open3.capture3(*cmd)
  abort "#{cmd.first} failed: #{stderr}" unless status.success?
  stdout
end

def verify_package(path, version)
  info = capture("pkgutil", "--check-signature", path)
  abort "Wrong Installer identity" unless info.match?(/1\. Developer ID Installer: .+ \(#{TEAM}\)/)
  capture("xcrun", "stapler", "validate", path)
  capture("spctl", "--assess", "--type", "install", path)
  Dir.mktmpdir do |dir|
    capture("pkgutil", "--expand-full", path, "#{dir}/product")
    component = "#{dir}/product/SpooktacularComponent.pkg"
    receipt = File.read("#{component}/PackageInfo")
    abort "Wrong component or version" unless receipt.include?('identifier="com.spooktacular.app.pkg"') &&
                                              receipt.include?(%(version="#{version}"))
    payload = "#{component}/Payload"
    app = "#{payload}/Applications/Spooktacular.app"
    cli = "#{payload}/usr/local/bin/spook"
    abort "Unexpected CLI" unless FileUtils.compare_file(cli, "#{app}/Contents/Helpers/spook")
    { app => "com.spooktacular.app", cli => "com.spooktacular.app.cli" }.each do |file, id|
      rule = %(anchor apple generic and certificate leaf[subject.OU] = "#{TEAM}" and identifier "#{id}")
      capture("codesign", "--verify", "--strict", "--deep", "-R=#{rule}", file)
    end
    if Template.verifies_in_installer?(version)
      script = File.read("#{component}/Scripts/postinstall")
      checks, restore = script.split('/bin/bash "$control" restore', 2)
      abort "Missing installer signature checks" unless restore && checks.include?("codesign --verify --strict --deep") &&
                                                        checks.include?(TEAM) && checks.include?("com.spooktacular.app.cli")
    end
    if Gem::Version.new(version) >= Gem::Version.new("0.3.0")
      script = "#{app}/Contents/Resources/service-control"
      abort "Invalid service resource" unless File.file?(script) && !File.symlink?(script) && !File.executable?(script)
      abort "Mismatched maintenance scripts" unless FileUtils.compare_file(script, "#{component}/Scripts/service-control")
    else
      abort "Missing service helper" unless File.executable?("#{payload}/Library/PrivilegedHelperTools/com.spooktacular.app.service")
    end
    capture("mandoc", "-T", "lint", "-W", "warning", "#{payload}/usr/local/share/man/man1/spook.1")
  end
end

release = JSON.parse(capture("gh", "api", "repos/#{REPO}/releases/latest"))
tag = release.fetch("tag_name")
version = tag.delete_prefix("v")
abort "Expected stable release vX.Y.Z" unless tag == "v#{version}" && Template::VERSION.match?(version) &&
                                          !release["prerelease"] && !release["draft"]
file = "Spooktacular-#{version}-macos-arm64.pkg"
assets = release.fetch("assets").to_h { |a| [a.fetch("name"), a] }
unless assets.key?(file)
  abort "Missing installer for #{tag}" if File.exist?(CASK)
  puts "Waiting for the first signed installer. #{tag} is ZIP-only."
  exit 0
end
asset = assets.fetch(file)
abort "Unexpected download location" unless asset.fetch("browser_download_url") ==
  "https://github.com/#{REPO}/releases/download/#{tag}/#{file}"
digest = asset.fetch("digest").delete_prefix("sha256:")
body = Template.render(version, digest)
if File.exist?(CASK)
  current = File.read(CASK)
  previous = current[/^  version "([^"]+)"/, 1]
  abort "Invalid previous version" unless Template::VERSION.match?(previous)
  abort "Refusing a downgrade" if Gem::Version.new(version) < Gem::Version.new(previous)
  abort "Existing release has changed" if previous == version && !current.include?(%(sha256 "#{digest}"))
  exit 0 if body == current && !verify_only
end
checksum = "#{file}.sha256"
assets.fetch(checksum)
Dir.mktmpdir("spook-release") do |dir|
  capture("gh", "release", "download", tag, "--repo", REPO, "--pattern", file, "--pattern", checksum, "--dir", dir)
  path = "#{dir}/#{file}"
  abort "Digest mismatch" unless Digest::SHA256.file(path).hexdigest == digest &&
                                 File.read("#{path}.sha256") == "#{digest}  #{file}\n"
  Provenance.verify(REPO, release, path, &method(:capture))
  verify_package(path, version)
end
if verify_only
  puts "Verified #{tag} without changing the cask."
  exit 0
end
FileUtils.mkdir_p(File.dirname(CASK))
File.write(CASK, body)
instructions = <<~TEXT
  #{MARKER}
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
  #{MARKER}
TEXT
readme = File.read("README.md")
abort "Missing README markers" unless readme.scan(MARKER).length == 2
File.write("README.md", readme.sub(/#{MARKER}.*?#{MARKER}/m, instructions.strip))
puts "Verified #{tag} and generated #{CASK}."
