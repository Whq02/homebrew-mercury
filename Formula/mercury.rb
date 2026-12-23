# Homebrew formula for Mercury — the tap is github.com/Whq02/homebrew-mercury
#   brew install Whq02/mercury/mercury
# The sha256 values come from the release's SHA256SUMS.txt.
class Mercury < Formula
  desc "AI coding sessions in your terminal, on the providers you choose"
  homepage "https://mercury-cli.ai"
  version "2.0.1"
  license "SEE LICENSE IN https://github.com/Whq02/MercuryCLI/blob/main/LICENSE.md"

  on_macos do
    on_arm do
      url "https://github.com/Whq02/MercuryCLI/releases/download/#{version}/mercury-v#{version}-macos-arm64.tar.gz"
      sha256 "69664d5c9cba2df62ecf88f3a9bc1460874cae1f0f0db40af9c31a2b370a4f1b"
    end
    on_intel do
      url "https://github.com/Whq02/MercuryCLI/releases/download/#{version}/mercury-v#{version}-macos-x64.tar.gz"
      sha256 "72fe121ca59203009762f00302a0ab8ec532ae5e02f204bdc0b084eed01bd8f1"
    end
  end
  on_linux do
    on_arm do
      url "https://github.com/Whq02/MercuryCLI/releases/download/#{version}/mercury-v#{version}-linux-arm64.tar.gz"
      sha256 "d04c1b31e141ee3a8e41e884f8358cb0a6dca12f89310a26a4ae7d61577519a6"
    end
    on_intel do
      url "https://github.com/Whq02/MercuryCLI/releases/download/#{version}/mercury-v#{version}-linux-x64.tar.gz"
      sha256 "931cde28c73c0160b45ff7c01f96640081d6c3cbdc4141098ad0e2e8d10607f6"
    end
  end

  # Mercury 2.0 installs itself in the user's own folder: the versions are in
  # ~/.quicksilver/versions and ~/.local/bin/mercury starts the active one. A
  # Mercury that runs from a keg does not know that place: `mercury health`
  # reads its install as unknown, and it unpacks its tools beside itself. So
  # the keg holds the release archive as packed, and this formula's command
  # installs it with the archive's own `mercury install`, which checks the
  # signature of the archive before it installs. The sha256 values of this
  # formula tie the archive to the release: Homebrew installs no download
  # that has a different sum. skip_clean keeps Homebrew's cleaner out of the
  # archive.
  skip_clean "libexec"

  def install
    libexec.install Dir["*"]
    (bin/"mercury").write <<~SH
      #!/bin/bash
      if [ -z "${HOME:-}" ]; then
        echo "mercury: HOME is not set" >&2
        exit 1
      fi
      payload="#{libexec}"
      self="#{opt_bin}/mercury"
      stable="$HOME/.local/bin/mercury"
      # At ~/.local/bin/mercury stands the launcher of an installed Mercury
      # (it gets every start), or what this formula's 1.1 left there: a link
      # to this command, or a 1.1 launcher that has no install. --force
      # replaces only those and this command on PATH. Mercury refuses every
      # other `mercury` in its own words.
      ours=yes
      if [ -L "$stable" ]; then
        [ "$stable" -ef "$self" ] || ours=
      elif [ -f "$stable" ]; then
        if grep -q 'managed by quicksilver ''update' "$stable" 2>/dev/null; then
          exec "$stable" "$@"
        elif grep -q 'mercury-''managed-shim' "$stable" 2>/dev/null; then
          versions="${MERCURY_VERSIONS_DIR:-${MERCURY_CONFIG_DIR:-${MERCURY_HOME:-$HOME/.mercury}}/versions}"
          [ -f "$versions/current.txt" ] && exec "$stable" "$@"
        else
          ours=
        fi
      elif [ -e "$stable" ]; then
        ours=
      fi
      found="$(type -P mercury)"
      if [ -n "$found" ] && [ "$found" != "$stable" ] && ! [ "$found" -ef "$self" ]; then
        ours=
      fi
      "$payload/mercury" install ${ours:+--force} >&2 || exit $?
      # This command must never start itself.
      if [ "$stable" -ef "$self" ]; then
        echo "mercury: $stable is still a link to this command, so Mercury is not installed. Remove the link, then run mercury again: rm '$stable'" >&2
        exit 1
      fi
      exec "$stable" "$@"
    SH
    (bin/"mercury").chmod 0755
  end

  def caveats
    <<~EOS
      The first time that you run `mercury`, it installs Mercury #{version} in your user folder.
      After that, Mercury updates itself: run `mercury update`.
      To remove the `mercury` command, run `mercury install --uninstall`, then `brew uninstall mercury`.
      The installed versions, your settings and your sessions stay in `~/.quicksilver`.
    EOS
  end

  test do
    manifest = JSON.parse((libexec/"manifest.json").read)
    assert_equal manifest["sha256"], (libexec/"mercury").sha256
    assert_match "Mercury #{version}", shell_output("#{bin}/mercury --version")
  end
end
