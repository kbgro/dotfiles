# Tmux Configuration

## Local configuration

Copy any of these templates into `${XDG_CONFIG_HOME:-$HOME/.config}/tmux`
without the `.example` suffix, then edit the paths for your machine.
Git ignores the local copies if your tmux configuration points to this checkout.

| Template | Used for |
| --- | --- |
| [open-roots.example](open-roots.example) | Directory and Git worktree pickers (`prefix+F`, `prefix+G`) |
| [session-roots.example](session-roots.example) | Session picker (`prefix+S`) |
| [notes-dir.example](notes-dir.example) | Notes search and today's note (`prefix+H`, `prefix+T`) |

Set `TMUX_NOTES_DIR` to override the notes directory. For goals, set `VIMWIKI_PATH`
and `TMGOAL_PROJECTS_DIR` to use your own wiki and checkout directories.
Put project-specific commands in the local tmgoal JSON files described below.

## Extensions

- tmgoal: Vimwiki goal picker and resumable goal sessions (`prefix+O`).
- tmh: tmux here, create tmux session in this directory.
- tmopen: fzf directory and Git worktree picker for tmux.
- tmbuffer: fzf paste-buffer picker with content search; Enter pastes and `r` renames.
- azpr: fzf Azure DevOps pull-request picker for tmux.
- home-size: status-bar size of ~ and free space on /home (red at 95% full).

### Vimwiki goals

`tmg` opens the Goals picker from a regular Bash terminal and attaches to the
selected goal. Inside tmux, `prefix+O` opens the picker in a popup. Press
`Ctrl+n` to add a goal with a deadline
such as `6h`, a budget such as `1h`, and an optional Azure DevOps item ID.
`Enter` opens or resumes the goal's tmux session. `Ctrl+e` opens the goal page,
`Alt+e` opens its code, `Ctrl+d` marks the goal done, and `Alt+d` deletes it
after confirmation. Deleting hides the goal from the picker and counts while
keeping its notes, diary links, and worktree. Use `tmgoal restore <goal-id>` to
bring it back. The editor defaults to Neovim and can be changed with `TMGOAL_EDITOR`.

Both `Ctrl+d` and `tmgoal done <goal-id>` check the goal's branches and registered
worktrees before marking it done. The project's checked-out branch and the default branch
on `origin` serve as merge targets, using their local and remote-tracking refs.
Every goal branch must be merged into one of those refs, and the worktrees must
be clean. Goal removes each worktree and deletes its local branch with
`git branch -d` before recording completion. If a check or cleanup fails, the
goal stays open and reports the blocker. Squash merges generally leave the
original commits outside the base's ancestry.

Inside a goal session, press `Alt+g` to return to the goal window, `Alt+e`
for code, or `Alt+n` for notes. The code and notes shortcuts reuse their
editor windows. `Alt+e` asks for a project folder if one cannot be inferred.
Outside goal sessions, tmux passes these keys to the active application.

Press `Alt+c` inside a goal session to open a new shell in its worktree.
Use `Alt+e` first if the worktree still needs to be set up.

Press `Alt+t` inside a goal session to show or hide its floating terminal.
On first open, it starts in the ready goal worktree, the existing project
checkout, or the goal folder. Opening it does not create a Git branch.
The shell and its commands keep running while hidden. Run `exit` in the
popup to end the shell.

Press `Alt+r` inside a goal session to run its project tool from the goal's
existing worktree. The `run` window keeps the output after the command exits.
Press `Alt+r` again to rerun it in the same window or return to it while
the command is still running.

For code, the picker matches the goal's area to a Git checkout under
`TMGOAL_PROJECTS_DIR` or asks for the project folder. The default project
directory is `Projects` beside the wiki directory. The picker remembers the
project and reuses its registered `<project>-wt/<goal-id>` worktree. If the
worktree is missing, `Alt+e` opens an fzf picker for the project's worktrees.
Select a worktree to start from its checked-out commit, choose the suggested
default, or enter a branch or commit manually. Choose `feature`, `bugfix`,
`chore`, or `release` when adding a goal with `Ctrl+n`, or pass
`tmgoal add --branch-type <type>` from a script. Feature is the default for
new goals and older goals without a saved type. Branches use
`<prefix>/<goal-id>-<title-slug>` with prefixes `feature`, `fix`, `chore`, and
`release`. Existing `goals/<goal-id>` branches can still be reopened.
From a script, use
`tmgoal open-code <goal-id> --base <ref>` to supply the starting point.

Projects can provide their own provisioning command in
`${XDG_CONFIG_HOME:-~/.config}/tmgoal/project-tools.json`. Keys match the
checkout directory name. Values are command argument arrays, such as
`{"ExampleApp": ["example-tool", "new", "--goal"]}`. The command runs from
the main checkout with the goal ID and resolved starting commit appended.
It receives `TMGOAL_PROJECT_DIR`, `TMGOAL_WORKTREE`, `TMGOAL_GOAL_DIR`, and
`TMGOAL_BRANCH` (the branch to create or reuse).
It must provision the specified registered worktree and return success before
the picker opens it. Press `Alt+e` again to retry a failed setup. To override
the configuration location, set `TMGOAL_PROJECT_TOOLS_FILE`.

Run commands are configured independently in
`${XDG_CONFIG_HOME:-~/.config}/tmgoal/project-runners.json`, or in the file
named by `TMGOAL_PROJECT_RUNNERS_FILE`. For a library, point the entry to
its test script, for example `{"ExampleLib": ["./scripts/test"]}`.
The command receives `TMGOAL_GOAL_ID`, `TMGOAL_PROJECT_DIR`,
`TMGOAL_WORKTREE`, and `TMGOAL_GOAL_DIR`. Use an argument of `{goal_id}`
if the tool takes the ID on its command line.
To check whether a project can start before opening its run window, use an
runner object with a `preflight` command, as in the example below.
If the check fails, its message appears in the tmux status line.
Set `debug_processes` on the runner to supply Neovim's attach picker. The
command runs in the current checkout with
`TMGOAL_PROJECT_DIR` and `TMGOAL_WORKTREE` set. Print one tab-separated
`name<TAB>pid` row per attachable process. An empty result means no processes
are available. Run `tmgoal debug-processes` from the checkout to see the rows.

Project tools can live in `$VIMWIKI_PATH/tools` and be exposed on your
`PATH` through symlinks in `~/.local/bin`. Keep any environment variables or
local settings those tools expect on your machine.

Set `dashboard` on a runner to show a status sidebar in the `Alt+r` window.
Click a service or select it with the arrow keys and Enter to follow its logs.
Choose **Startup output** to return to the launcher output. Press `r` to run
the restart command or `q` to close the dashboard. If all reported services
are active, the dashboard skips startup. If startup is already in progress,
the dashboard follows its output.

The `status` command prints tab-separated rows containing a service group,
service name, state, and an optional list of published ports. Set `restart`
to run a separate command when you press `r`. It accepts `{goal_id}` as an
argument and defaults to the runner's `command`. Each `logs`
entry maps a group to a command and
replaces a `{service}` argument with the selected service name.

For example, put this in `project-runners.json` and replace `ExampleApp`
with your checkout directory name and the script arguments with your commands.

```json
{
  "ExampleApp": {
    "command": ["./scripts/dev", "up"],
    "preflight": ["./scripts/dev", "check-up"],
    "debug_processes": ["./scripts/dev", "debug-processes"],
    "dashboard": {
      "restart": ["./scripts/dev", "restart-app"],
      "status": ["./scripts/dev", "status"],
      "logs": {
        "app": ["./scripts/dev", "logs", "{service}"],
        "compose": ["./scripts/dev", "logs", "--compose", "{service}"]
      }
    }
  }
}
```

The `tmgoal-preview` tool launches the dotfiles checkout's tmux config with
a separate server and disposable state. Exit the preview to return to the
goal's `run` window.

Goal pages live under `goals/<id>-<description>/index.md` in
`VIMWIKI_PATH` (default `~/docs`). A goal session starts in that
folder. The picker links open goals from the dated Vimwiki diary under
**Priorities by project**. Finished goals keep their existing diary links.

When you open a goal with a recognized Git project, tmgoal links
`docs/superpowers` in the goal folder and its registered worktree to
`$VIMWIKI_PATH/superpowers/<project-folder-name>/`. Opening a new worktree
sets up its link after provisioning. Goals for the same project share
edits through these links.

On first use, tmgoal merges existing files and folders into the shared
directory. Identical files can share a path. If two files at the same
path differ, a file blocks a directory, or an existing symlink points
elsewhere, tmgoal reports the conflict before replacing either directory.
Resolve the conflicting paths and reopen the goal. Migration handles
regular files and folders. If a directory being migrated contains a symlink
or special file, tmgoal reports its path for manual review. Git will show
changes in the worktree if the project tracks any of the migrated docs.

The Goals picker shows **Spent / Budget** and **Last worked**. Time follows the
foreground goal session, including across its windows. Leaving that session or
going 10 minutes without tmux input pauses the timer. Select a goal and type in
its session to resume. To change the idle timeout, set `TMGOAL_IDLE_SECONDS` in
the server environment before starting tmux. Time history is stored in
`goals/.timing.json` in the wiki.

Use `tmgoal list --json` to get the listed goals with their total tracked time
in `spent_seconds`, including any active time. `--date YYYY-MM-DD` selects the
diary date. The time total covers all work on each goal.

Goal sessions have a second status row with timer state, time until due,
elapsed time against budget, and the count of completed goals linked from
today's diary. It refreshes with the top bar every three seconds.
On the right, the active code window shows `Code` with the absolute checkout
path. Other windows in the goal session show `Notes` with the absolute goal
folder path. Long paths shorten from the left when space is tight.
The top bar shows the number of unfinished goals across all sessions.

### tmopen

`tmopen` must be run inside tmux. It opens a selected directory in a new
window, or switches to/creates a session with `--session`:

```sh
tmopen
tmopen --git
tmopen --session
tmopen --git --session
tmopen --session --depth 2 --roots-file session-roots   # prefix+S
tmopen --roots ~/projects ~/dotfiles
```

Git mode lists repositories and linked worktrees with branch and dirty-state
information. It does not modify Git state.

Search roots are read from `${XDG_CONFIG_HOME:-$HOME/.config}/tmux/open-roots`,
one path per line. Blank lines and lines beginning with `#` are ignored. If the
file is absent or empty, `$HOME` is used. `--roots-file NAME` reads another file
in the same folder instead (prefix+S uses `session-roots`). No folder path is
written in `tmux.conf` or the scripts: they live only in these files.

`prefix+S` switches to the session for a folder up to two levels under
a root in `session-roots`, or creates one named `parent/folder` like `tmh`.
`--depth` skips hidden folders and `node_modules`.

The tmux bindings are `prefix+F` for directories and `prefix+G` for Git
repositories/worktrees. `prefix+P` opens active Azure DevOps pull requests
with a live preview. `prefix+g` opens lazygit (`fall install lazygit`) in a
popup for the current pane's directory. `prefix+s` and `prefix+w` are fzf
pickers for sessions and for windows across all sessions.
`prefix+=` opens the buffer picker: Enter pastes the selected buffer into the
pane that opened the picker, and `r` prompts for a new name. The picker shows
the buffer name and its first non-empty line; search matches the full content.
Search is exact text, and matches are highlighted in the preview.

In copy mode (`prefix+[` or mouse scroll) the keys work like vim: `v` starts a
selection, `Ctrl-v` toggles a block selection, `y` copies to the system
clipboard and exits.

### Azure pull requests

Press `l` in the picker to toggle between active PRs and the last 20 merged ones.

`azpr` requires the Azure DevOps extension for Azure CLI and an authenticated
`az` session. `prefix+P` first asks for a project, then shows its active PRs
with details and policy status. Use `m` to merge after confirmation or `a` to
enable auto-complete; Azure DevOps still enforces repository policies and
permissions.

### Bash command notifications

`bash/rc.bash` loads the prompt hook (run `~/dotfiles/bash/setup.sh` once).
Commands that run for five seconds or longer emit a terminal bell when their
prompt returns. tmux then marks the window in the status bar, lists it first
with a 🔔 in the `prefix+w` picker, and sends a desktop notification naming
`session:window` (skipped when you are already looking at that window).

### Session snapshots

`tmsave` records every session, window (name, layout) and pane folder in
`~/.local/state/tmux/snapshot.tsv`, keeping the previous five as `.1`–`.5`.
The status bar runs it every 5 minutes, but only once `tmrestore` has run on
the current server, so a fresh server after a crash cannot overwrite the good
snapshot. `prefix+C-s` saves now.

`tmrestore` runs once when the tmux server starts and recreates any saved
session that does not already exist; `prefix+C-r` runs it again. Programs and
scrollback are not restored, except that panes running `nvim`, `lazygit`,
`htop` or `btop` (override with `TMRESTORE_CMDS`) get the command started
again. To restore an older snapshot: `tmrestore ~/.local/state/tmux/snapshot.tsv.1`.

Test: `tmux/extensions/test/tmsave` (uses its own tmux server).

### Work notes

`tmnotes` works on the folder in `${XDG_CONFIG_HOME:-$HOME/.config}/tmux/notes-dir`
(override with `TMUX_NOTES_DIR`).

* `prefix+H` searches every note as you type (ripgrep, smart case) with a
  preview; Enter opens the line in nvim in a new `notes` window.
* `prefix+T` shows today's note (`Notes/DD.MM.YY/today.md`) rendered with glow,
  or the latest note if today's doesn't exist yet. `q` closes it.

### Work items

`prefix+i` lists the folders in the nearest `items/` directory above the
current pane (newest id first, previewing `handover.md` or `notes.md`). Enter
switches to the window named after the item id (e.g. `2449`) if it exists;
otherwise it opens one in the folder that holds `items/` and types
`claude 'review items/<item>/handover.md and ask questions first before
starting implementation'` into its shell, so quitting Claude leaves the window
open. The default `prefix+i` (window info) is replaced.
