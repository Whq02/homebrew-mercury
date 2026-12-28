# Homebrew formula for Mercury — the tap is github.com/Whq02/homebrew-mercury
#   brew install Whq02/mercury/mercury
# The sha256 values come from the release's SHA256SUMS.txt.
class Mercury < Formula
  desc "AI coding sessions in your terminal, on the providers you choose"
  homepage "https://mercury-cli.ai"
  version "2.0.3"
  license "SEE LICENSE IN https://github.com/Whq02/MercuryCLI/blob/main/LICENSE.md"

  on_macos do
    on_arm do
      url "https://github.com/Whq02/MercuryCLI/releases/download/#{version}/mercury-v#{version}-macos-arm64.tar.gz"
      sha256 "2b93ff6b574623562a1e22662aef5393b39646fb0ebada24d08f00a437a9dc66"
    end
    on_intel do
      url "https://github.com/Whq02/MercuryCLI/releases/download/#{version}/mercury-v#{version}-macos-x64.tar.gz"
      sha256 "ce2d3216fa4e6b338c137a2bb54121c9fae95768510593f3e8e30d6d17e23293"
    end
  end
  on_linux do
    on_arm do
      url "https://github.com/Whq02/MercuryCLI/releases/download/#{version}/mercury-v#{version}-linux-arm64.tar.gz"
      sha256 "afa323a33de88164c6b771556e1631168e1f90f429e1f803b69c8da3edf15f72"
    end
    on_intel do
      url "https://github.com/Whq02/MercuryCLI/releases/download/#{version}/mercury-v#{version}-linux-x64.tar.gz"
      sha256 "7c1365eb5fcb39f193c79a59bbe801b948da6daac7f08b1c593795d2e89bc4b9"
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
      For a new installation, run `mercury`.
      After `brew upgrade mercury`, run `mercury update` to use the new version.
      To remove the `mercury` command, run `mercury install --uninstall`, then `brew uninstall mercury`.
      Your settings and sessions stay in `~/.quicksilver`.
    EOS
  end

  test do
    manifest = JSON.parse((libexec/"manifest.json").read)
    assert_equal manifest["sha256"], (libexec/"mercury").sha256
    assert_match "Mercury #{version}", shell_output("#{bin}/mercury --version")
  end
end
