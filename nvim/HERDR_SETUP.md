# Herdr Desktop Companion Guide

Minimal, standalone setup guide for **Herdr Desktop** (`herdr-app` + `herdr-core`) across macOS, Linux, and Windows. This workspace setup is completely decoupled from Neovim—run your editor, Playwright CLI tests, and AI coding agents side-by-side in Herdr panes/tabs.

---

## 1. Install `herdr-app` + `herdr-core`

The desktop installer provisions both `herdr-app` (the native GUI) and `herdr-core` (`hc`, the background multiplexer runtime).

### macOS & Linux
```bash
curl -fsSL https://releases.herdr.dev/app/install.sh | sh
```
*(macOS alternative: download the `.dmg` from [herdr.dev](https://herdr.dev) and drag Herdr into `/Applications`.)*

### Windows (PowerShell)
```powershell
powershell -c "irm https://releases.herdr.dev/app/install.ps1 | iex"
```

### Headless / Remote Hosts (`herdr-core` Only)
Install only the `herdr-core` (`hc`) runtime on remote Linux/macOS servers or Windows dev boxes that don't need the GUI:

```bash
# macOS / Linux
curl -fsSL https://releases.herdr.dev/core/install.sh | sh
```

```powershell
# Windows (PowerShell)
powershell -c "irm https://releases.herdr.dev/core/install.ps1 | iex"
```

---

## 2. Configuration (`~/.config/herdr-app`)

Herdr stores all settings, keybindings, themes, and layouts as plain text files in `~/.config/herdr-app` (on Windows: `%USERPROFILE%\.config\herdr-app`), making them straightforward to track in dotfiles:

```text
~/.config/herdr-app/
├── settings.json    # Font, theme, notifications, general preferences
├── keys.json        # Custom global keybindings
├── layouts/         # Saved workspace/pane layout definitions
├── themes/          # Color schemes
├── mods/            # Optional UI JS extensions
└── AGENTS.md        # Reference guide so AI agents can edit Herdr config safely
```

---

## 3. Agent Status Reporting (OSC 7501)

Herdr tracks live pane states (`working`, `blocked`, `idle`, `done`) natively using **OSC 7501** (the Program Status Protocol) rather than brittle screen scraping.

### Claude Code (`CLAUDE_CODE_DISABLE_AGENT_VIEW=1`)
Newer versions of Claude Code (v2.1.139+) default to launching the TUI inside an isolated background PTY supervisor (`bg-pty-host`). Because that background PTY sits outside Herdr's pane, Claude Code's OSC 7501 status updates never reach `herdr-core`, leaving Claude without live status indicators in Herdr's sidebar.

**Fix:** Export `CLAUDE_CODE_DISABLE_AGENT_VIEW=1` so Claude Code runs its TUI directly inside the Herdr terminal pane.

- **macOS / Linux (`~/.zshrc` or `~/.bashrc`):**
  ```bash
  export CLAUDE_CODE_DISABLE_AGENT_VIEW=1
  ```
- **Windows (PowerShell `$PROFILE`):**
  ```powershell
  $env:CLAUDE_CODE_DISABLE_AGENT_VIEW = "1"
  ```
- **One-off invocation:**
  ```bash
  CLAUDE_CODE_DISABLE_AGENT_VIEW=1 claude
  ```

### Gemini CLI & Custom Scripts (OSC 7501 Escape Sequence)
Any CLI tool, wrapper, or hook running inside a Herdr pane can report status directly via OSC 7501:

```bash
# Syntax: printf '\e]7501;state=<working|blocked|idle|done>:app=<app-name>\e\\'
printf '\e]7501;state=working:app=gemini\e\\'
printf '\e]7501;state=blocked:app=gemini\e\\'
printf '\e]7501;state=done:app=gemini\e\\'
```

If your installed version of **Gemini CLI** does not emit OSC 7501 natively yet (or you want explicit sidebar states around long-running tasks/tests), wrap it in a small shell helper or hook:

```bash
# Example ~/.zshrc / ~/.bashrc helper to emit OSC 7501 states cleanly
herdr_status() {
  printf '\e]7501;state=%s:app=%s\e\\' "$1" "${2:-shell}"
}

# Example wrapper for Gemini CLI
gemini-herdr() {
  herdr_status working gemini
  gemini "$@"
  herdr_status done gemini
}
```

*(In PowerShell, emit the same sequence with ``[Console]::Write("`e]7501;state=working:app=gemini`e\")``.)*

---

## 4. SSH Remote Machine Setup

Herdr Desktop can surface workspaces and agents running on remote servers or VMs directly in your local sidebar over standard SSH.

1. **Configure passwordless key auth in `~/.ssh/config`:**
   ```sshconfig
   Host dev-box
     HostName 192.0.2.50
     User dev
     IdentityFile ~/.ssh/id_ed25519
   ```
   Verify non-interactive login works first:
   ```bash
   ssh dev-box
   ```

2. **Ensure `herdr-core` is installed on the remote host** (see Section 1 headless install).

3. **Register the remote host with Herdr:**
   ```bash
   herdr machine add dev-box --label "Dev Box"
   ```

4. **Connect:**
   - **Desktop GUI:** Select **Dev Box** in the Herdr sidebar/machine switcher to open and monitor remote panes alongside local tabs.
   - **CLI:** Attach directly with `herdr --remote dev-box`.
