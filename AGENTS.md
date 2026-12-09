# AGENTS.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Personal Fish-shell dotfiles that install packages and symlink configuration for the terminal, IDEs, editors, and CLI tools. Based on [caarlos0/dotfiles.fish](https://github.com/caarlos0/dotfiles.fish). Everything is Fish script; there is no compiled code.

## Commands

- **Install / upgrade everything:** `./bootstrap.fish` (or `fish ./bootstrap.fish`) from the repo root. Re-running it is the upgrade path — modules detect what is already present and upgrade or skip rather than reinstall.
- **Run the dependency tests:** `fish tests/deps.fish` from the repo root. This is what CI runs. It validates that every package name in the `pre_modules/pkg_manager/*` lists resolves against `brew`/`brew --cask` and that every VS Code extension in `modules/vscode/extensions` installs. There is no separate build or lint step.
- **Working directory matters:** every entry point computes `DOTFILES_ROOT` from `pwd -P`, so scripts must be run from the repo root. Running them from elsewhere breaks all the `$DOTFILES_ROOT/...` source and path lookups.

## Architecture

The whole system is a module runner. `bootstrap.fish` sources `lib/*`, checks prerequisites (`fish`, `git`, `vim`, `curl`, plus `brew` on macOS or `apt` on Linux), then iterates in two ordered passes:

1. `pre_modules/*/init.fish` — bootstrap-the-bootstrapper steps that must run first: the package manager (`pkg_manager`), the Fish plugin manager (`fisher`), `git`, and `krew`.
2. `modules/*/init.fish` — per-tool configuration: `fish`, `vim`, `tmux`, `iterm2`, `k9s`, `vscode`.

Each module is a self-contained directory whose `init.fish` is the entry point. The glob order (`pre_modules/*` then `modules/*`) is the execution order, so a new tool is added by creating a new directory with an `init.fish`, not by editing the bootstrap. A module's `init.fish` re-derives `DOTFILES_ROOT` and re-sources `lib/` because it is also invoked standalone by `bootstrap.fish` via `run_with_prefix fish $init`.

**Shared library (`lib/`)**, sourced by every script:
- `log.fish` — the output vocabulary (`make`, `success`, `skip`, `info`, `abort`, `info_installation_complete`, …). `abort` exits non-zero; modules chain `and`/`or` on these so a failed step aborts the whole run.
- `utils.fish` — `lnWithBackup` and `lnFishFolder`, the symlink helpers that back up an existing target to `<file>.backup` before hard-linking the repo's copy into place. This is how config is "installed": files are linked from the repo into `$HOME`/`~/.config`, so edits in the repo take effect live.
- `run_with_prefix.fish` — runs a command with its stdout/stderr indented under the current step, for nested progress output.

**Config as data vs. code.** Package and extension sets are plain newline-delimited list files, kept separate from the install logic that reads them:
- `pre_modules/pkg_manager/{brew,brew_cask,brew_custom,apt}` — package name lists; `brew.fish`/`apt.fish` iterate them.
- `modules/fish/fisher_list` — Fish plugins installed by `fisher`.
- `modules/vscode/extensions` — VS Code extension IDs.

To add a package or extension, edit the corresponding list file; do not touch the installer script. The `tests/` scripts validate these same list files, so a new entry is covered by CI automatically.

**Platform branching.** macOS is the primary target (CI runs `macos-latest`); Linux/`apt` support is partial and marked `TODO` in places. Branch on `uname -s` the way `bootstrap.fish` and `pre_modules/pkg_manager/init.fish` already do rather than assuming a package manager.
