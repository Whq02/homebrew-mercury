# homebrew-mercury

The Homebrew tap for [Mercury](https://mercury-cli.ai), a terminal harness for software development.

```sh
brew install Whq02/mercury/mercury
mercury
```

`brew install` downloads the Mercury release archive for your system from
[github.com/Whq02/MercuryCLI/releases](https://github.com/Whq02/MercuryCLI/releases).
The first time that you run `mercury`, it installs Mercury in your user folder.
It puts the `mercury` command in `~/.local/bin` and adds that folder to your `PATH`.
After that, Mercury updates itself. To update it, run `mercury update`.

If you installed Mercury 1.1 with `brew`, `brew upgrade` installs Mercury 2. It does not ask first.
The first start of Mercury 2 copies your settings, sign-ins, chats and memory from 1.1.
It does not change the folder of 1.1, `~/.mercury`.

There are archives for macOS (Apple silicon and Intel) and for Linux (x64 and arm64).
On Windows, install Mercury with the PowerShell line at https://mercury-cli.ai.

To remove the `mercury` command, run `mercury install --uninstall`, then `brew uninstall mercury`.
The installed versions, your settings and your sessions stay in `~/.quicksilver`.
To remove them also, delete that folder. If you want to keep your chats, do not delete it.

Source, issues and the licence: https://github.com/Whq02/MercuryCLI
