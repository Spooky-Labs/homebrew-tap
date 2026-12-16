# frozen_string_literal: true

module Template
  VERSION = /\A(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)\.(?:0|[1-9]\d*)\z/
  SHA256 = /\A[0-9a-f]{64}\z/

  def self.render(version, digest)
    raise "Invalid release version" unless VERSION.match?(version)
    raise "Invalid SHA-256" unless SHA256.match?(digest)

    File.read(File.expand_path("../templates/spooktacular.rb", __dir__))
        .sub("__VERSION__", version).sub("__SHA256__", digest)
  end
end
