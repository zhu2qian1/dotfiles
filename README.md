# dotfiles

The repo mirrors `$HOME`, so top-level dotfiles are symlinked straight into it.
Both installers are idempotent; an existing real file or a foreign link is moved
aside to `<name>.bak`.

```sh
bash install.sh             # install (Linux / WSL)
bash install.sh --dry-run   # show what would happen, change nothing
bash install.sh --doctor    # report link state, shell wiring and missing tools
bash install-extra-tools.sh # shell add-ons (zsh plugins, fzf Tab completion) + tree-sitter CLI

pwsh -File install.ps1              # install (Windows)
pwsh -File install.ps1 -DryRun      # show what would happen, change nothing
pwsh -File install.ps1 -Doctor      # report link state, profile and missing tools
```

## Layout

| path | linked to | notes |
| --- | --- | --- |
| `.profile`, `.bashrc`, `.zshrc`, `.zprofile`, `.zshenv`, `.vimrc`, ... | `~/<name>` | top level, linked wholesale |
| `.config/*` | `~/.config/<name>` | per entry, never the whole `~/.config` |
| `.config/herdr/*` | `~/.config/herdr/<name>` | per entry -- herdr keeps its socket, logs and `session.json` alongside |
| `.config/herdr/config.windows.toml` | `~\.config\herdr\config.windows.toml` | Windows only (`install.ps1`); herdr reads it only via `HERDR_CONFIG_PATH` |
| `.config/systemd/user/*` | `~/.config/systemd/user/<name>` | per entry -- `systemctl --user enable` and snap write their own links there |
| `.claude/skills/*` | `~/.claude/skills/<name>` | per entry -- Claude Code syncs claude.ai skills into `~/.claude/skills/synced/` |
| `.claude/*` | `~/.claude/<name>` | per entry -- `~/.claude` also holds Claude Code's own state |
| `scripts/`, `doc/`, `backup/`, `.vscode/`, `CLAUDE.md`, `install-extra-tools.sh` | -- | not linked; see `IGNORE` in `install.sh` |

`.config/shell/README.md` covers the shell config shared by bash and zsh, and
its load order.

`install-extra-tools.sh` clones the shell add-ons that the config uses when
present but no distro packages everywhere -- fzf-tab-completion and the zsh
plugins (zsh-autosuggestions, zsh-syntax-highlighting,
zsh-history-substring-search, zsh-completions) -- into `~/.local/share`. It
needs only git, skips a zsh plugin the OS package already provides, and
`--update` fast-forwards existing clones. `--dry-run` shows what it would do.
It also installs the tree-sitter CLI for Neovim; see
[Neovim tree-sitter](#neovim-tree-sitter).

On Windows, `install.ps1` links the entries actually used there --
`.config/{komorebi,PowerShell,nvim,starship,ghostty,yazi,ripgrep,whkdrc}`,
`.config/herdr/config.windows.toml` and the top-level
`.vimrc`, `.gvimrc`, `.wezterm.lua`, `.psmux.conf`, plus `.claude/statusline.sh`
as a single file and each `.claude/skills/*` that has a `SKILL.md` -- and appends a one-line stub
to the CurrentUserAllHosts profile of both PowerShell 7+ and Windows PowerShell
5.1, so the profile body stays in `.config/PowerShell/profile.ps1`.
`komorebi.json` resolves its bar and application configs through
`KOMOREBI_CONFIG_HOME`, which must point at `~/.config/komorebi`; `-Doctor` checks
that. Creating symlinks needs developer mode or an elevated shell.

herdr on Windows uses its own `.config/herdr/config.windows.toml` instead of
the Linux `config.toml`: custom key commands run through `cmd.exe /d /c` there
(`%VAR%`, and `scripts/herdr/*.ps1` instead of the `.sh` scripts), and there is
no `$SHELL` to fall back on, so `default_shell` is set to `pwsh`. herdr still
defaults to `~\.config\herdr\config.toml` on Windows, so the Windows file is
selected with the user environment variable `HERDR_CONFIG_PATH`, which must
point at `~\.config\herdr\config.windows.toml`; `-Doctor` checks that. Keep the
two files in step apart from those differences.

`~/.profile` holds PATH and anything non-interactive shells need; `~/.bashrc` and
`~/.zshrc` are only loaders. zsh never reads `~/.profile` by itself, so
`~/.zprofile` (login shells) and `~/.zshenv` (`ssh host 'cmd'`) hand it over.

## Neovim tree-sitter

The IDE profile (`NVIM_PROFILE=ide nvim`) uses nvim-treesitter's `main` branch
for syntax highlighting in languages Neovim ships no parser for
(`lua/ide/plugins/treesitter.lua`). Svelte is the reason it exists: Neovim has
no `svelte` syntax file at all, so without the parser a `.svelte` buffer gets
only the language server's semantic tokens -- identifiers are coloured, but
keywords, strings, comments and types inside `<script lang="ts">` are not.

nvim-treesitter builds each parser locally, which needs

- the **tree-sitter CLI, 0.26.1 or later** -- distro packages are usually far
  older (Ubuntu 24.04 ships 0.20), and nvim-treesitter does not support the npm
  package;
- a **C compiler** (`cc`, `gcc` or `clang`; on Ubuntu `sudo apt install build-essential`);
- `curl` and `tar`.

On Linux / WSL, `install-extra-tools.sh` takes care of the CLI:

```sh
bash install-extra-tools.sh             # install tree-sitter if missing or too old
bash install-extra-tools.sh --update    # also refresh a copy it downloaded itself
```

With Homebrew on `PATH` it runs `brew install tree-sitter-cli`, so `brew upgrade`
keeps it current. Otherwise it downloads the prebuilt binary from the latest
GitHub release to `~/.local/bin/tree-sitter`, which `~/.profile` puts ahead of
`/usr/bin` and so shadows an outdated distro package. It warns when no C
compiler is found. `install.sh --doctor` lists `tree-sitter` among the tools.

On Windows there is no installer step: put `tree-sitter.exe` on `PATH`
(`tree-sitter-windows-x64.gz` from the
[releases](https://github.com/tree-sitter/tree-sitter/releases), decompressed)
along with a C compiler. `install.ps1 -Doctor` lists it as well.
[doc/nvim-treesitter-windows.md](doc/nvim-treesitter-windows.md) walks through
the CLI, MSVC Build Tools or `$env:CC`, and the usual failures.
`scripts\nvim\check-windows-env.ps1` checks everything the Neovim config needs
on Windows (versions, compiler, built parsers, mason runtimes) without changing
anything, and exits 1 if a required piece is missing.

Once the CLI is in place, the next Neovim start builds the missing parsers in
the background; reopen the buffer to see the highlighting. Without it Neovim
starts normally and prints one warning naming the parsers it could not build.
`:checkhealth nvim-treesitter` reports the CLI version and each parser.

## Laptop lid

Closing the lid suspends on battery, but on AC the machine stays up with only the
built-in display turned off, so it can keep running as a clamshell CI box. That
takes two pieces.

logind decides whether to suspend. Its config lives under `/etc` and is not
tracked here; `HandleLidSwitch=suspend` (the default) keeps applying on battery:

```sh
sudo mkdir -p /etc/systemd/logind.conf.d
printf '[Login]\nHandleLidSwitchExternalPower=ignore\n' | sudo tee /etc/systemd/logind.conf.d/lid.conf
sudo systemctl kill -s HUP systemd-logind
```

GNOME leaves the panel lit when the lid closes without a suspend, so
`.config/systemd/user/lid-screen-off.service` watches UPower's `LidIsClosed` and
switches mutter's `PowerSaveMode`. After `install.sh`:

```sh
systemctl --user daemon-reload
systemctl --user enable --now lid-screen-off.service
```

Lid detection is up to the firmware. On a Dell Inspiron 14 5410 the BIOS
"Lid Switch" option was disabled and the lid never read as closed, so check
`cat /proc/acpi/button/lid/*/state` with the lid half shut first. Also note that
the GDM login screen suspends after 20 idle minutes even on AC, which matters
if the machine reboots unattended.

## ghostty

Besides the font settings, `.config/ghostty/config.ghostty` adds font-size
bindings for JIS keyboards. There `+` is Shift+`;`, so the press arrives as
`ctrl+shift++` and misses the default `ctrl++`: ghostty does not match a shifted
character against an unshifted binding ([discussion #7243](https://github.com/ghostty-org/ghostty/discussions/7243)).
`ctrl+shift++` and `ctrl+;` are bound to `increase_font_size` explicitly.

It also enables the ssh integration:

```
shell-integration-features = ssh-env,ssh-terminfo
```

ghostty sends `TERM=xterm-ghostty`, but that terminfo entry ships only with the
ghostty package itself, so hosts without ghostty installed do not have it (Ubuntu's
`ncurses-term` does not include it either). When the entry cannot be found, tmux
exits immediately with `missing or unsuitable terminal: xterm-ghostty`.
`ssh-terminfo` pushes the entry to the remote host on connect via `infocmp`/`tic`
(the remote needs `tic`), and if that fails, `ssh-env` falls back to
`TERM=xterm-256color`. Enabling both is ghostty's recommended setup.

For connections where the integration is unavailable, install the entry by hand,
once per host:

```sh
infocmp -x xterm-ghostty | ssh <host> 'mkdir -p ~/.terminfo && tic -x -o ~/.terminfo -'
```

`-o ~/.terminfo` matters: without it, linuxbrew's `tic` writes into a versioned
directory under its Cellar, which `brew upgrade ncurses` wipes and the system
ncurses never looks at.

`ssh-terminfo` walks into the same trap, because it runs whatever `tic` comes
first on the remote's `PATH`: on a host with linuxbrew the entry lands in the
Cellar, where the system ncurses -- and therefore zsh -- never finds it. The
fallback does not save it either, since ghostty decides by running `infocmp`,
which finds the Cellar copy and reports success, so `ssh-env` keeps
`TERM=xterm-ghostty` instead of falling back. ghostty also caches the host as
done and never retries. The result is an unknown `TERM` inside zsh: no `el` and
no `cub1`, so ZLE redraws the line by overprinting it from column 0 and the
prompt's Nerd Font glyphs collapse into `?`, which looks like characters piling
on top of each other. Check with `/usr/bin/infocmp xterm-ghostty` on the remote
(the absolute path matters -- linuxbrew's `infocmp` answers from the Cellar),
and repair it there without another round trip:

```sh
infocmp -x xterm-ghostty | tic -x -o ~/.terminfo -
```

## Claude Code statusline

`.claude/statusline.sh` renders the Claude Code status line. It reads the session
JSON on stdin and prints three lines: model and git, rate limits, and session
state (prompt cache, context usage, and a warning when Claude Code is running
outside a multiplexer):

```
[Opus 5 (medium)]  ~/dotfiles  dotfiles  main
7d: 30.00% (Resets at 2026-09-07), 5h: 12.00% (Resets at 2026-09-03 20:46:40)
Cache expires at 21:12:05 (recache: 70.0k), ctx: 7.00%  ⚠ not in herdr/tmux: closing this terminal ends the session
```

| field | colour |
| --- | --- |
| path (`$HOME` shortened to `~`) | cyan |
| git worktree, prefixed `⑂` when it is a linked worktree | magenta |
| branch, or `(detached)` | green |
| prompt cache expiry / cold state, with re-cache size | blue |
| multiplexer warning | yellow |

The shell no longer starts a multiplexer automatically, so the warning appears
whenever none of `TMUX`, `STY`, `ZELLIJ` or `HERDR_ENV` is set, as a reminder to
start one. The statusline runs as a child of `claude`, so it sees exactly the
environment `claude` was launched from.

Percentages (7d / 5h rate limits and context window usage) are rounded to two
decimals, since the payload sometimes carries values like `7.0000001`. The 7d
reset shows only the date; the 5h reset keeps the time.

The cache expiry comes from `prompt_cache.expires_at` (Claude Code v2.1.251 or
later) and shows only the time, since the TTL is 5 minutes or 1 hour. It is
shown only while `prompt_cache.warm` is true, and turns into `Cache cold` after
that; Claude Code re-renders the status line at `expires_at`, so the switch
happens without needing `refreshInterval`. `recache` is
`prompt_cache.recache_tokens_if_cold`, the tokens the next request re-writes if
the cache is cold by then (the last request's input plus cache reads and
writes). It is omitted right after a compaction, when Claude Code reports it as
`null`, and whenever the session has not observed prompt caching at all.

Needs `jq` and `git`. Both are called exactly once; `date` is called once per
timestamp the payload carries (at most three times), which keeps a render at
roughly 11 ms.
`cygpath` is invoked only for Windows-shaped paths, so Linux never forks it.

Wiring it up is manual, because `~/.claude/settings.json` also holds credentials
and machine-local state and is therefore not tracked here. After running
`install.sh` or `install.ps1`, add:

```json
"statusLine": { "type": "command", "command": "~/.claude/statusline.sh" }
```

## Machine-local config

`~/.config/shell/local.sh` holds secrets and per-machine overrides for both
shells and is gitignored (`local.bash` / `local.zsh` for anything shell-specific).
Seed it from the example:

```sh
cp ~/.config/shell/local.sh.example ~/.config/shell/local.sh
```

Machines set up before the move from `.config/bash` still have their
`local.bash` in the old directory, where nothing reads it any more;
`install.sh --doctor` flags that.
