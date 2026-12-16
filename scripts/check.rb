# frozen_string_literal: true

require_relative "render"
require "tmpdir"
require "fileutils"
require "digest"

Dir.mktmpdir("spook-tap") do |dir|
  candidate = File.join(dir, "spooktacular.rb")
  live = "Casks/spooktacular.rb"
  if File.exist?(live)
    content = File.read(live)
    version = content[/^  version "([^"]+)"/, 1]
    digest = content[/^  sha256 "([^"]+)"/, 1]
    abort "Generated cask differs from its template" unless content == Template.render(version, digest)
  else
    content = Template.render("1.2.3", Digest::SHA256.hexdigest("test fixture"))
  end
  File.write(candidate, content)
  system("ruby", "-c", candidate, exception: true)
  # Evaluate a local candidate without adding a tap, trusting it, or running its hooks.
  system({ "HOMEBREW_NO_AUTO_UPDATE" => "1", "HOMEBREW_DEVELOPER" => "1" },
         "brew", "ruby", "-e", "candidate = #{candidate.dump}\n" + <<~'RUBY', exception: true)
    require "cask/cask"
    def cask(token, &block)
      item = Cask::Cask.new(token, &block)
      abort "Wrong artifacts" unless item.artifacts.map { |a| a.class.dsl_key }.sort == [:pkg, :postflight_steps, :uninstall].sort
      abort "Wrong artifact" unless item.url.to_s.end_with?("/v#{item.version}/Spooktacular-#{item.version}-macos-arm64.pkg")
      puts "Homebrew parsed #{item.token} #{item.version} with install, configuration and removal steps."
    end
    load candidate
  RUBY
end
