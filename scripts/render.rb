# frozen_string_literal: true

module Template
  VERSION = /\A(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)\z/
  SHA256 = /\A[0-9a-f]{64}\z/

  def self.render(version, digest)
    raise "Invalid release version" unless VERSION.match?(version)
    raise "Invalid SHA-256" unless SHA256.match?(digest)

    # Preserve the published 0.2 cask until a package with the sealed resource ships.
    legacy = Gem::Version.new(version) < Gem::Version.new("0.3.0")
    name = legacy ? "spooktacular-legacy.rb" : "spooktacular.rb"
    template = File.read(File.expand_path("../templates/#{name}", __dir__))
    requirement = '-R=anchor apple generic and certificate leaf[subject.OU] = "4AM5US9G8B" and identifier "com.spooktacular.app"'
    template.gsub("__REQUIREMENT__", requirement).sub("__VERSION__", version).sub("__SHA256__", digest)
  end
end
