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
  future = File.join(dir, "candidate.rb")
  File.write(future, Template.render("0.3.0", Digest::SHA256.hexdigest("completion fixture")))
  File.write(candidate, content)
  system("ruby", "-c", candidate, exception: true)
  # Evaluate a local candidate without adding a tap, trusting it, or running its hooks.
  system({ "HOMEBREW_NO_AUTO_UPDATE" => "1", "HOMEBREW_DEVELOPER" => "1" },
         "brew", "ruby", "-e", "candidate = #{candidate.dump}\nfuture = #{future.dump}\n" + <<~'RUBY', exception: true)
    require "cask/cask"
    def cask(token, &block)
      item = Cask::Cask.new(token, &block)
      expected = [:pkg, :postflight_steps, :uninstall]
      if Gem::Version.new(item.version.to_s) >= Gem::Version.new("0.3.0")
        expected << :generate_completions_from_executable
        completion = item.artifacts.find { |a| a.class.dsl_key == :generate_completions_from_executable }
        abort "Wrong completion command" unless completion&.commands == ["/usr/local/bin/spook", "--generate-completion-script"]
        abort "Missing shell" unless completion.shells.sort == [:bash, :fish, :zsh]
      end
      abort "Wrong artifacts" unless item.artifacts.map { |a| a.class.dsl_key }.sort == expected.sort
      abort "Wrong artifact" unless item.url.to_s.end_with?("/v#{item.version}/Spooktacular-#{item.version}-macos-arm64.pkg")
      puts "Homebrew parsed #{item.token} #{item.version} with install, configuration and removal steps."
    end
    load candidate
    load future
  RUBY
end
