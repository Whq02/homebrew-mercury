# Homebrew formula for Mercury — the tap is github.com/Whq02/homebrew-mercury
#   brew install Whq02/mercury/mercury
# The sha256 values come from the release's SHA256SUMS.txt.
class Mercury < Formula
  desc "AI coding sessions in your terminal, on the providers you choose"
  homepage "https://mercury-cli.ai"
  version "1.1.3"
  license "SEE LICENSE IN https://github.com/Whq02/MercuryCLI/blob/main/LICENSE.md"

  on_macos do
    on_arm do
      url "https://github.com/Whq02/MercuryCLI/releases/download/v1.1.3/mercury-v1.1.3-macos-arm64.tar.gz"
      sha256 "8e1e3838594288dc32302cc71ee1fa012b6a4194b2e3516da051ee53e7db7109"
    end
    on_intel do
      url "https://github.com/Whq02/MercuryCLI/releases/download/v1.1.3/mercury-v1.1.3-macos-x64.tar.gz"
      sha256 "e53b6fa92a13074ca3ce8ef60993f19323291ea8003dfb8ef2002ce7b91613d3"
    end
  end
  on_linux do
    on_intel do
      url "https://github.com/Whq02/MercuryCLI/releases/download/v1.1.3/mercury-v1.1.3-linux-x64.tar.gz"
      sha256 "95d7d08afeb64b48556ad66e1aa3627847038857e750e1adb55bf304b21d5476"
    end
  end

  # Mercury's payload is signed as packed, and Homebrew alters a keg after
  # `install` returns: it moves LICENSE.md and NOTICE out of libexec, its cleaner
  # deletes a Python RECORD, and on macOS its linkage step rewrites the IDs of
  # the dynamic libraries and signs them again. `mercury health --deep` then
  # reads TAMPERED. skip_clean keeps the cleaner out of libexec; what the other
  # two alter is kept as packed in a tar and put back after the install.
  skip_clean "libexec"

  def install
    # The archive is self-contained (bundle + its own Node runtime + ripgrep);
    # it lives whole under libexec and the launcher is called by its real path.
    libexec.install Dir["*"]
    as_packed = %w[LICENSE.md NOTICE]
    as_packed += Dir.glob("**/*.{dylib,node,so}", File::FNM_DOTMATCH, base: libexec) if OS.mac?
    as_packed.select! { |path| (libexec/path).file? && !(libexec/path).symlink? }
    (prefix/"as-packed").mkpath
    system "tar", "-cf", prefix/"as-packed/payload.tar", "-C", libexec, *as_packed
    # The native library's header has no room for the longer ID Homebrew writes,
    # so its linkage step fails on it. It waits in the tar until that step is over.
    rm Dir[libexec/"vendor/native/**/*.{dylib,node}"] if OS.mac?
    # The release this formula installs writes the launcher of Mercury's own
    # installer to ~/.local/bin/mercury at every start. From a Homebrew install
    # that launcher cannot run, and ahead of Homebrew on PATH it is the command
    # the shell finds. Mercury leaves a file in that place alone when it is not
    # that launcher, so this wrapper keeps a link to itself there. Restore
    # `bin.write_exec_script libexec/"mercury"` with the release that fixes it.
    (bin/"mercury").write <<~SH
      #!/bin/bash
      if [ -n "${HOME:-}" ] && [ -z "${MERCURY_VERSIONS_DIR:-}" ]; then
        mercury_home="${MERCURY_CONFIG_DIR:-${MERCURY_HOME:-$HOME/.mercury}}"
        mercury_link="$HOME/.local/bin/mercury"
        [ -f "$HOME/.mercury/versions/current.txt" ] && mercury_home="$HOME/.mercury"
        if [ ! -f "$mercury_home/versions/current.txt" ]; then
          if [ ! -e "$mercury_link" ] && [ ! -L "$mercury_link" ]; then
            mkdir -p "$HOME/.local/bin" 2>/dev/null && ln -s "#{opt_bin}/mercury" "$mercury_link" 2>/dev/null
          elif [ -f "$mercury_link" ] && [ ! -L "$mercury_link" ] && grep -q 'mercury-managed-''shim' "$mercury_link" 2>/dev/null; then
            ln -sf "#{opt_bin}/mercury" "$mercury_link" 2>/dev/null
          fi
        fi
      fi
      exec "#{libexec}/mercury" "$@"
    SH
    (bin/"mercury").chmod 0755
  end

  if respond_to?(:post_install_steps)
    post_install_steps do
      run "tar", args: ["-xpf", "{{prefix}}/as-packed/payload.tar", "-C", "{{libexec}}"]
    end
  else
    def post_install
      system "tar", "-xpf", prefix/"as-packed/payload.tar", "-C", libexec
    end
  end

  def caveats
    <<~EOS
      If `mercury` stops with "no managed install", a launcher that Mercury
      left in ~/.local/bin is shadowing this one. Put this formula's in its place:
        ln -sf "#{opt_bin}/mercury" ~/.local/bin/mercury
    EOS
  end

  test do
    assert_match "Mercury", shell_output("#{bin}/mercury --version")
    system libexec/"vendor/node/bin/node", libexec/"verify-artifact.mjs", "--deep"
  end
end
