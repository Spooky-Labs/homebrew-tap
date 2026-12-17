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
  modern = File.join(dir, "modern.rb")
  File.write(modern, Template.render("0.4.2", Digest::SHA256.hexdigest("installer verification fixture")))
  File.write(candidate, content)
  system("ruby", "-c", candidate, exception: true)
  # Evaluate a local candidate without adding a tap, trusting it, or running its hooks.
  system({ "HOMEBREW_NO_AUTO_UPDATE" => "1", "HOMEBREW_DEVELOPER" => "1" },
         "brew", "ruby", "-e", "candidate = #{candidate.dump}\nfuture = #{future.dump}\nmodern = #{modern.dump}\n" + <<~'RUBY', exception: true)
    require "cask/cask"
    def cask(token, &block)
      item = Cask::Cask.new(token, &block)
      expected = [:pkg, :postflight_steps, :uninstall]
      if Gem::Version.new(item.version.to_s) >= Gem::Version.new("0.3.0")
        expected << :generate_completions_from_executable
        completion = item.artifacts.find { |a| a.class.dsl_key == :generate_completions_from_executable }
        abort "Wrong completion command" unless completion&.commands == ["/usr/local/bin/spook", "--generate-completion-script"]
        abort "Missing shell" unless completion.shells.sort == [:bash, :zsh]
        resource = "/Applications/Spooktacular.app/Contents/Resources/service-control"
        steps = item.artifacts.find { |a| a.class.dsl_key == :postflight_steps }.steps
        uninstall = item.artifacts.find { |a| a.class.dsl_key == :uninstall }.directives
        early = uninstall.fetch(:early_script)
        abort "Missing removal check" unless early[:executable] == "/usr/bin/codesign" && early[:must_succeed] &&
                                             early[:args].first(3) == %w[--verify --strict --deep] &&
                                             early[:args][3].include?("4AM5US9G8B")
        if Gem::Version.new(item.version.to_s) >= Gem::Version.new("0.4.2")
          abort "Unexpected postflight steps" unless steps.length == 1
        else
          abort "Missing legacy verification" unless steps.length == 2 && !steps.first["allow_failure"] &&
                                                      early[:args] == steps.first["args"]
        end
        configure = steps.last
        abort "Wrong configuration script" unless configure["sudo"] && configure["args"] == [resource, "configure"]
        abort "Wrong removal script" unless uninstall.dig(:script, :args) == [resource, "detach"] &&
                                           uninstall.dig(:script, :must_succeed) && uninstall.dig(:script, :sudo)
      end
      abort "Wrong artifacts" unless item.artifacts.map { |a| a.class.dsl_key }.sort == expected.sort
      abort "Wrong artifact" unless item.url.to_s.end_with?("/v#{item.version}/Spooktacular-#{item.version}-macos-arm64.pkg")
      puts "Homebrew parsed #{item.token} #{item.version} with install, configuration and removal steps."
    end
    load candidate
    load future
    load modern
  RUBY
end
