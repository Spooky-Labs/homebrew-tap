# frozen_string_literal: true

require "digest"
require "json"
require "tmpdir"
require_relative "provenance"

def rejected
  yield
  abort "Untrusted release accepted"
rescue SystemExit => e
  raise if e.success?
end

Dir.mktmpdir do |dir|
  path = File.join(dir, "installer.pkg")
  File.write(path, "installer fixture")
  repo = "example/project"
  release = { "tag_name" => "v0.4.3", "assets" => [], "body" => "" }
  Provenance.verify(repo, release, path) { raise "Unexpected legacy check" }
  release["tag_name"] = "v0.4.4"
  calls = []
  verify = lambda do |*cmd|
    calls << cmd
    "a" * 40
  end
  Provenance.verify(repo, release, path, &verify)
  expected = ["gh", "attestation", "verify", path, "--repo", repo,
              "--bundle", File.join(dir, "Spooktacular-0.4.4.sigstore.json"),
              "--signer-workflow", "#{repo}/.github/workflows/release.yml",
              "--source-ref", "refs/tags/v0.4.4", "--source-digest", "a" * 40]
  abort "Missing provenance constraints" unless calls.last == expected
  rejected do
    Provenance.verify(repo, release, path) { |*cmd| cmd[1] == "release" ? exit(1) : "b" * 40 }
  end
  release["body"] = Provenance::LOCAL_NOTICE
  digest = Digest::SHA256.file(path).hexdigest
  local = lambda do |*cmd|
    if cmd.last.include?("/git/ref/")
      { object: { type: "tag", sha: "c" * 40 } }.to_json
    else
      { object: { type: "commit" }, tag: "v0.4.4",
        message: "SHA256 #{'e' * 64}\nPKG-SHA256 #{digest}" }.to_json
    end
  end
  Provenance.verify(repo, release, path, &local)
  File.write(path, "wrong bytes")
  rejected { Provenance.verify(repo, release, path, &local) }
  release["assets"] << { "name" => "Spooktacular-0.4.4.sigstore.json" }
  rejected { Provenance.verify(repo, release, path, &local) }
end
puts "Provenance checks passed."
