# frozen_string_literal: true

module Provenance
  LOCAL_NOTICE = "**Locally built release. No CI build provenance is available.**"

  def self.verify(repo, release, path, &capture)
    tag = release.fetch("tag_name")
    version = tag.delete_prefix("v")
    return if Gem::Version.new(version) < Gem::Version.new("0.4.4")

    proof = "Spooktacular-#{version}.sigstore.json"
    api = "repos/#{repo}"
    if release.fetch("body").lines.first.to_s.strip == LOCAL_NOTICE
      abort "Conflicting build origins" if release.fetch("assets").any? { |a| a.fetch("name") == proof }
      ref = JSON.parse(capture.call("gh", "api", "#{api}/git/ref/tags/#{tag}")).fetch("object")
      abort "Expected an annotated local release tag" unless ref.fetch("type") == "tag"
      annotation = JSON.parse(capture.call("gh", "api", "#{api}/git/tags/#{ref.fetch('sha')}"))
      message = annotation.fetch("message")
      abort "Invalid local release tag" unless annotation.fetch("tag") == tag &&
        annotation.dig("object", "type") == "commit" &&
        message.match?(/^SHA256 [0-9a-f]{64}$/) &&
        message.lines.grep(/^PKG-SHA256 /).map(&:chomp) == ["PKG-SHA256 #{Digest::SHA256.file(path).hexdigest}"]
      return
    end

    commit = capture.call("gh", "api", "#{api}/commits/#{tag}", "--jq", ".sha").strip
    abort "Invalid release commit" unless commit.match?(/\A[0-9a-f]{40}\z/)
    dir = File.dirname(path)
    capture.call("gh", "release", "download", tag, "--repo", repo, "--pattern", proof, "--dir", dir)
    capture.call("gh", "attestation", "verify", path, "--repo", repo,
                 "--bundle", File.join(dir, proof), "--signer-workflow", "#{repo}/.github/workflows/release.yml",
                 "--source-ref", "refs/tags/#{tag}", "--source-digest", commit)
  end
end
