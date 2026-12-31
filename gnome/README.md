# 🍎 Mac-like GNOME desktop (Ubuntu)

Tweaks that make an Ubuntu **GNOME desktop** feel like macOS. These only make
sense on a graphical GNOME session — **not** on Mac, Windows, or headless/remote
Linux boxes — so they live here instead of in `./install`.

[`apply.sh`](apply.sh) sets the GNOME settings from this repo, and makes Toshy
load my blocks in [`toshy/`](toshy/):

```bash
gnome/apply.sh          # apply (safe to run again)
gnome/apply.sh --check  # only show differences
```

Settings go one way, from the repo to the machine: to keep a change made in a
GUI, copy it into `apply.sh`, or the next run reverts it.

## New machine

Point Claude Code at this file:

> Set up the Mac-like GNOME desktop per `gnome/README.md` on this machine.

Do these in order. "Me" steps need a password, a dialog or a click, so Claude
asks for them and waits.

| # | Who | Step |
| --- | --- | --- |
| 1 | Me | `./install` from the repo root (sudo) |
| 2 | Me | Install GNOME Tweaks and Extension Manager (§3, sudo) |
| 3 | Claude, me | Claude requests Window Calls Extended (§2) and Grand Theft Focus (§3); I accept each dialog |
| 4 | Me | Run Toshy's bootstrap (§2, interactive) |
| 5 | Me | `./install` again, now that Toshy exists, to link its blocks |
| 6 | Claude | `gnome/apply.sh`, then `gnome/apply.sh --check` |
| 7 | Me, Claude | Ghostty as the terminal (§7): I run the sudo commands, Claude the rest |
| 8 | Claude | VSCode keybindings (§2), if VSCode is installed |
| 9 | Claude, me | Firefox theme ([runbook](firefox/README.md)); I turn off the Title Bar |
| 10 | Me | Log out and back in, then try the shortcuts in a GUI app and a terminal |

The WhiteSur theme (§4) is optional: skip it unless I ask.

---

## 1. Firefox window/tab theme

macOS traffic-light window buttons + right-aligned tab close buttons in Firefox.
Own runbook (it has a manual step): [`firefox/README.md`](firefox/README.md).

## 2. Keyboard: macOS-style shortcuts (Toshy)

[Toshy](https://github.com/RedBearAK/toshy) remaps modifiers so `Cmd`-based
shortcuts (copy/paste, tab switching, etc.) work like macOS.

- Install with Toshy's official bootstrap (this is what was used here — it
  downloads into `~/Downloads/toshy_<timestamp>/` and runs `setup_toshy.py`):

  ```bash
  bash -c "$(curl -L https://raw.githubusercontent.com/RedBearAK/toshy/main/scripts/bootstrap.sh || wget -O - https://raw.githubusercontent.com/RedBearAK/toshy/main/scripts/bootstrap.sh)"
  ```

  It's interactive and sets up systemd user services (`toshy-config.service`
  et al.), autostart entries, and `~/.local/bin/toshy-*` scripts. Config ends up
  in `~/.config/toshy`; the tray/GUI is `toshy-gui`. Installed versions here:
  config `2026.06.21`, keymapper `xwaykeyz 1.23.3` (check with `toshy-versions`).
- **My blocks:** `./install` links `~/.config/toshy-blocks` to
  [`toshy/`](toshy/), and `apply.sh` replaces whatever is between each pair of
  `SLICE_MARK` comments of the same name in `~/.config/toshy/toshy_config.py`
  with a line that loads that file. The marks survive Toshy upgrades. After
  editing a block (or pulling a change), run `toshy-services-restart`.
- **Left Option accents in Ghostty:** Toshy's "Level3 via Left Alt" overlay
  (on by default) lets the left Option type accents and symbols like the right
  one, but skips every terminal. My `user_apps` block extends it to Ghostty.

  Trade-off: in Ghostty, left Option + letter, digit or punctuation is no longer
  Alt/Meta (e.g. `Option+B`/`F` in the shell; `Esc` then the key still works).

- **VSCode shortcuts:** Toshy doesn't recognize VSCode's current window class, so
  none of its VSCode shortcuts apply (in the integrated terminal, Ctrl+C doesn't
  interrupt and Cmd+C does). My `user_custom_lists` block adds the class.

  Toshy then sends Ctrl+Insert for Cmd+C, which VSCode's terminal ignores on
  Linux, so add these to VSCode's `keybindings.json`:

  ```json
  {
      "key": "ctrl+insert",
      "command": "workbench.action.terminal.copySelection",
      "when": "terminalFocus && terminalTextSelected && isLinux"
  },
  // Claude Code has its own selection, which it copies with Ctrl+Shift+C
  {
      "key": "ctrl+insert",
      "command": "workbench.action.terminal.sendSequence",
      "args": { "text": "\u001b[99;6u" },
      "when": "terminalFocus && terminalAltBufferActive && !terminalTextSelected && isLinux"
  }
  ```

- **Ctrl+D in the VSCode terminal:** Toshy treats all of VSCode as a GUI app and
  turns physical Ctrl+D into Delete (as in macOS text fields), so it can't end a
  shell or Claude Code. My `user_apps` block passes it through.

  Trade-off: in the VSCode editor, Ctrl+D no longer deletes forward; it selects
  the next occurrence, like Cmd+D.

- **Wayland/GNOME dependency:** Toshy needs a shell extension to read the focused
  window. This machine uses **Window Calls Extended**
  (`window-calls-extended@hseliger.eu`) — install it via Extension Manager (§3)
  and enable it, or Toshy's setup will prompt for it.
- **Mac keyboard layout** (optional, Toshy does the real work; kept for parity):
  `apply.sh` selects `us+mac`.

- **External Ergodox EZ:** Toshy types keyboards per-device and adapts its
  modifier remapping to each. The MacBook's built-in keyboard matches its
  `Apple` list, but the Ergodox matches nothing and falls through to the
  `Windows` default — which swaps Alt↔Super so the key *innermost* to the
  spacebar acts as Cmd. My [Oryx layout](../keyboards/README.md) already puts
  Cmd/Super in the Mac position, so that swap flips Cmd and Option. My
  `kbtype_override` block declares it an Apple keyboard. It matches exact device
  names, which come from `toshy-devices` (or
  `grep Name /proc/bus/input/devices`): check them if a firmware flash renames
  the board.

## 3. GNOME Tweaks + Extension Manager

The tools used to manage the rest (exact commands used here; installed versions
`gnome-tweaks 49.0-1`, Extension Manager `0.6.5` from Flathub):

```bash
sudo apt install gnome-tweaks

# Extension Manager is a Flatpak — ensure Flathub exists first (already set up here)
flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
flatpak install flathub com.mattjakeman.ExtensionManager
```

### Focus windows that ask for it (Grand Theft Focus)

Without it, clicking a link in Ghostty opens the tab but leaves Firefox in the
background, with a "Firefox is ready" notification.
[Grand Theft Focus](https://extensions.gnome.org/extension/5410/grand-theft-focus/)
focuses the window instead. It applies to every app, so a background window can
take focus while I'm typing; disable it in Extension Manager if that gets in the
way.

```bash
gdbus call --session --dest org.gnome.Shell.Extensions \
  --object-path /org/gnome/Shell/Extensions \
  --method org.gnome.Shell.Extensions.InstallRemoteExtension \
  grand-theft-focus@zalckos.github.com
```

## 4. Window controls: traffic lights on the left

macOS puts close/minimize/maximize on the **left**, and so does `apply.sh`.

This sets the *placement* for native GNOME apps. The colored-circle look in the
browser is handled by the Firefox theme (§1).

### Colored circles for native apps (optional — WhiteSur GTK theme)

For actual macOS-style colored window buttons across native apps, install the
[WhiteSur](https://github.com/vinceliuice/WhiteSur-gtk-theme) GTK theme. This is
what's on disk here (installed to `~/.themes`), though **it is not currently the
active theme — `Yaru-blue` is**, so treat it as available, not applied:

```bash
git clone https://github.com/vinceliuice/WhiteSur-gtk-theme.git ~/code/vinceliuice/WhiteSur-gtk-theme
cd ~/code/vinceliuice/WhiteSur-gtk-theme
./install.sh -m -a normal          # -m: monterey-style; -a normal: window-button variant
```

To actually switch to it (via GNOME Tweaks → Appearance, or gsettings):

```bash
gsettings set org.gnome.desktop.interface gtk-theme 'WhiteSur-Dark'
```

## 5. Dock: bottom + auto-hiding, like the macOS Dock

Ubuntu's built-in dock (`ubuntu-dock@ubuntu.com`) uses the Dash-to-Dock schema.
`apply.sh` moves it to the bottom and makes it auto-hide. `extend-height false`
is what makes it a compact, centered, macOS-style dock floating at the bottom
rather than a bar spanning the whole screen edge (`always-center-icons` keeps the
icons centered if that ever gets flipped back).

It sets every key outright, so it doesn't depend on Ubuntu's vendor defaults.
(That's also why it isn't a `dconf dump` of this path, which only records keys
changed from this machine's defaults and silently leans on the next box having
the same ones for `autohide`/`intellihide`.)

## 6. Trackpad (Apple bcm5974 clickpad)

This is an old Apple **bcm5974** clickpad: the whole surface is one physical
button. `apply.sh` sets it up like a Mac trackpad:

- **Tap to click** is on.
- **Tap-and-drag** (a tap-then-hold starting a drag) is off.
- **Right-click:** click or tap with two fingers (`click-method 'fingers'`).

`mouse-button-modifier` is left empty on purpose: Toshy maps physical
Control→Super in GUI apps, so GNOME's default `<Super>`+drag window-move would
turn a Ctrl+drag into a window move.

## 7. Terminal: Ghostty (default, and the only one in search)

[Ghostty](https://ghostty.org) is the terminal — it speaks the kitty keyboard
protocol, so Shift+Enter works in Claude Code with no config (Ptyxis/VTE can't).
Its own settings live in [`../ghostty/config`](../ghostty/config) (symlinked to
`~/.config/ghostty/config` by dotbot).

```bash
sudo apt install -y ghostty
```

Make it the default terminal, and stop Ubuntu's built-in **Ptyxis** (whose app
is literally named "Terminal", so it wins the "term" search) from showing up —
**without uninstalling it** (Ubuntu leans on it; removing it can break things):

```bash
# Default terminal for xdg-terminal-exec (what GNOME's default-applications
# terminal already points to) and the Debian x-terminal-emulator alternative:
printf '%s\n' 'com.mitchellh.ghostty.desktop' > ~/.config/xdg-terminals.list
sudo update-alternatives --set x-terminal-emulator /usr/bin/ghostty   # optional

# Hide Ptyxis from the app grid / search via a local override (reversible:
# just delete the file). Ptyxis stays installed and usable.
cp /usr/share/applications/org.gnome.Ptyxis.desktop ~/.local/share/applications/
sed -i '/^\[Desktop Entry\]/a NoDisplay=true' ~/.local/share/applications/org.gnome.Ptyxis.desktop
update-desktop-database ~/.local/share/applications
```

**Cmd+Return for fullscreen:** Ghostty sees Cmd and Ctrl as the same modifier
here, so my Toshy `user_apps` block sends it as a chord that Ghostty's config
binds.

(Search may take a moment or a re-login to drop Ptyxis. `~/.inputrc` in the repo
root also teaches bash's readline to treat Shift+Enter as a newline.)

## 8. Window tiling: Magnet-style shortcuts

Reproduces the [Magnet](https://magnet.crowdcafe.com/) shortcuts I use on macOS,
on the same physical keys. All of it runs on **Tiling Assistant**
(`tiling-assistant@ubuntu.com`), which Ubuntu preinstalls and enables — no extra
extension to add.

| Magnet | Physical keys | What GNOME binds |
| --- | --- | --- |
| Left / right half | `Ctrl`+`Option`+`←`/`→` | `<Super><Alt>Left` / `Right` |
| Top / bottom half | `Ctrl`+`Option`+`↑`/`↓` | `<Super><Alt>Up` / `Down` |
| Quarters (TL/TR/BL/BR) | `Ctrl`+`Option`+`U`/`I`/`J`/`K` | `<Super><Alt>u`/`i`/`j`/`k` |
| Maximize | `Ctrl`+`Option`+`Return` | `<Super><Alt>Return` |
| Center | `Ctrl`+`Option`+`C` | `<Super><Alt>c` |
| Move to other display | `Ctrl`+`Option`+`Cmd`+`←`/`→` | `<Super><Alt><Control>Left` / `Right` |

The binding strings look unrelated to the keys pressed because Toshy remaps
modifiers first — **in GUI apps only** (in `toshy_config.py` the `GUI - Mac kbd`
modmap is gated `not ctx_app_is_terminal`):

| Physical | GNOME sees (GUI apps) | GNOME sees (terminals) |
| --- | --- | --- |
| `Ctrl` | `Super` | `Ctrl` (unchanged) |
| `Option` | `Alt` | `Alt` |
| `Cmd` | `Ctrl` | `Ctrl` |

> **Don't use mutter's native tiling for this.** `org.gnome.mutter.keybindings
> toggle-tiled-left`/`-right` look like the obvious choice, but Tiling Assistant
> deliberately takes those over: it sets `org.gnome.mutter edge-tiling false` and
> clears `toggle-tiled-*` back to `@as []`. Setting them appears to work, then
> silently reverts (on shell reload / next login). An earlier version of this
> section documented that dead end. Everything below goes through Tiling
> Assistant's own schema instead.

### 8a. Shortcuts

`apply.sh` binds the table above on Tiling Assistant's schema, keeping its stock
bindings alongside. Move to other display is plain GNOME, not the extension:
`<Super><Shift>` arrows are the stock binding, kept, and the
`<Super><Alt><Control>` one is the Magnet parity.

### 8b. Conflicts that must be cleared

`shift-overview-up`/`-down` ship on `<Super><Alt>Up`/`Down` and win over the
tiling shortcuts: the symptom is top half working while **bottom half silently
does nothing**. (It's the app-grid zoom; unused here.) `apply.sh` clears both.

`switch-to-workspace-left`/`right` also have to give up their `<Super><Alt>`
arrows, the exact combo Magnet wants. They keep `<Super>Page_Up`/`Down` and
`<Control><Alt>` arrows, the latter being physical `Cmd`+`Option`+arrow.

### 8c. Behavior: make it act like Magnet

Out of the box Tiling Assistant is more opinionated than Magnet. Magnet moves
exactly the window you asked for and ignores everything else, so `apply.sh` turns
off:

- **Tiling popup:** after tiling, it offers other windows to fill the free space,
  and swallows the next keypress. Very confusing when driving purely by keyboard.
- **Tile groups:** they make tiling adapt to already-tiled neighbours instead of
  just taking the half/quarter asked for, and raise tiled windows together.

### 8d. Toshy keymap (required — the bindings alone don't work)

Two problems gsettings cannot solve:

1. Toshy's own `GenGUI overrides: Ubuntu` keymap matches `Super-Left`/`Right` and
   rewrites them to a workspace switch. It fires even with `Alt` also held, and
   `[bind,...]` keeps `Alt` down, so GNOME receives `Super+Alt+Page_Down` — bound
   to nothing. The arrows just die.
2. In terminals the modmap is disabled, so `Ctrl` never becomes `Super` and GNOME
   never sees the combos at all.

Both are fixed by claiming the combos earlier in the chain, in the
`User hardware keys` keymap of my [`user_apps` block](toshy/user_apps.py). That
slice is evaluated before the overrides and xwaykeyz is first-match-wins.

`tile_half` in the same block copies Magnet's "press again to jump to the next
display": repeating `Ctrl`+`Option`+`←`/`→` on a window moves it to the display
on that side (it keeps the same half, re-tiled to fit the new display). Toshy
can't see where a window is, only the last half it sent it to, so after dragging
one with the mouse, press the other arrow and then the one you want.

**Always test in both a GUI app and a terminal.** They take different code paths,
and a change can work in one while doing nothing in the other — that asymmetry is
the single biggest time sink in this section.
