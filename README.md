# Dotfiles

Personal configuration files for my development environment.

Structure
```
.
├── alacritty/    # Alacritty terminal configuration
├── bash/         # Bash config hooked into ~/.bashrc
├── devbox/       # Local VM manager
├── fall/         # Personal development package manager
├── nvim/         # Neovim configuration
├── opencode/     # OpenCode configuration and themes
└── tmux/         # Tmux configuration and extensions
```

## Components

### Alacritty

Configuration for the Alacritty terminal emulator.

* alacritty.toml — configuration

### Bash

The dotfiles own only part of the shell setup; `~/.bashrc` stays machine-local.

* rc.bash — history (100k lines, shared across tmux panes), Starship, zoxide,
  fzf key bindings (Ctrl-R history, Ctrl-T files, Alt-C cd), lazy nvm,
  tmux command notifications, aliases
* setup.sh — adds one line to `~/.bashrc` that sources rc.bash (safe to
  re-run, keeps a `~/.bashrc.bak`), and removes the nvm installer's eager
  loader lines, which rc.bash replaces

`nvm` itself loads only when you first run it; the newest installed Node is put
on `PATH` directly so `node`, `npm` and global tools work without it.

### Neovim

My Neovim configuration, written in Lua.

The configuration is organized into:

* init.lua — entry point
* options.lua — editor options
* mappings.lua — key mappings
* autocmds.lua — autocommands
* filetypes.lua — filetype configuration
* configs/ — plugin-specific configuration
* plugins/ — plugin declarations
* nvim-pack-lock.json — plugin lockfile

#### Vimwiki diary template

New dated diary notes use [the example template](nvim/report-template.example.md).
Copy it to `nvim/report-template.md` to keep a custom template in this checkout.
Git ignores that file. Set `NVIM_REPORT_TEMPLATE` to use a Markdown file at
another path. The template can use `{{date}}`, `{{report_heading}}`, and
`{{report_date}}`. Set `VIMWIKI_REPORT_NAME` to add a name to the report heading.

#### Debugging .NET

Install the adapter with `:MasonInstall netcoredbg` if it is missing. Open a
C# file from the app's checkout and press `<Space>db` to set a breakpoint.
Press `F6` to build the solution in Debug in the background. Press it again
while the build is running to cancel. The statusline shows the build target
and elapsed time, and a corner float shows the last four lines of live output.
A successful build briefly shows a green `100%` card. Build errors open in quickfix, where
`Enter` jumps to the source. Press `F5` from a C# file or anywhere in the
.NET project to choose a debug configuration.

- **Build and launch a DLL** builds the solution in Debug and prompts you to
  select the app's DLL under `bin/Debug` after the build succeeds.
- **Attach to a running process** connects to an existing app. When a tmgoal
  runner defines `debug_processes`, the picker displays the names and PIDs
  supplied by that command for the current checkout. Start the app with
  `Alt+R` before attaching from the Neovim code window in a goal session.

Breakpoints show as red dots. A yellow arrow and line highlight show where
execution stopped. The first stop opens Locals, Call Stack, Breakpoints,
Watches, and the debug console. Press `<Space>du` to toggle those panels.
Move between panes with `Ctrl+h/j/k/l`. In Locals, press `Enter` to expand a
value. In Call Stack or Breakpoints, press `o` to jump to the selected location.
In Watches, press `i` to enter an expression and `Enter` to add it.

`F5` continues, `F10` steps over, `F11` steps in, and `F12` steps out.
`<Space>de` inspects the value under the cursor and `<Space>dr` opens the
debug REPL. `<Space>dt` ends the debug session and leaves an attached app running.

### OpenCode

Configuration for OpenCode.

* opencode.json — OpenCode configuration
* tui.json — TUI configuration
* themes/ — custom themes

Put personal instructions in an `AGENTS.md` in your local OpenCode configuration
directory. Git ignores it when that directory is symlinked to this checkout.

### Tmux

Configuration and extensions for tmux.

* tmux.conf — main configuration
* extensions/ — custom tmux extensions
* README.md — tmux-specific documentation

Tests for the scripts live next to them: `bash/test/setup` and
`tmux/extensions/test/*`.

## Installation

Clone the repository:

```sh
git clone <repository-url> ~/dotfiles
cd ~/dotfiles
```

Then symlink the configuration files into their expected locations.

For example:

```sh
ln -s "$HOME/dotfiles/nvim" "$HOME/.config/nvim"
ln -s "$HOME/dotfiles/alacritty" "$HOME/.config/alacritty"
ln -s "$HOME/dotfiles/opencode" "$HOME/.config/opencode"
```

For tmux (the reload binding expects this path):

`ln -s "$HOME/dotfiles/tmux" "$HOME/.config/tmux"`

See [tmux local configuration](tmux/README.md#local-configuration) to set your
project roots, notes directory, and goal runners.

For Bash:

`~/dotfiles/bash/setup.sh`

Re-run it after installing nvm (the nvm installer adds its own loader back).

For fall:

`mkdir -p "$HOME/.local/bin" && ln -s "$HOME/dotfiles/fall/bin/fall" "$HOME/.local/bin/fall"`

Install the .NET SDK with `fall install dotnet`. It downloads the latest .NET 10.0 Linux x64 SDK tarball (set `DOTNET_CHANNEL` for another channel, e.g. `DOTNET_CHANNEL=11.0`), extracts it under `~/.dotnet`, and configures Bash, Zsh, and POSIX login profiles.

Install Docker on Debian with `fall install docker`. This adds the current user to Docker's group; log out and back in afterward. Docker group membership grants root-level control of the host.

For a devbox guest, start the machine and copy `fall` into the guest user's local bin:

```sh
devbox up agent-01
devbox setup agent-01
devbox ssh agent-01
fall list
```

Choose and install guest packages from the SSH session, for example `fall install core`.

To SSH to `agent-01` directly from the laptop without exposing host SSH:

```sh
devbox init agent-01 --force
devbox up agent-01
sudo ~/dotfiles/rdp/setup-devbox-ssh.sh
```

On the laptop, add the libvirt route and connect to the guest:

```sh
sudo ip route add 192.168.122.0/24 via 192.168.100.5
ssh vagrant@192.168.122.136
```

Add the laptop's public SSH key to `~/.ssh/authorized_keys` in the guest first if it is not already there.

Adjust the paths as needed for your environment.

## Notes

These are personal dotfiles and may assume specific tools, plugins, fonts, or system packages are installed. Configuration may need to be adapted before use on another machine.
