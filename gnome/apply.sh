#!/usr/bin/env bash
# Applies my GNOME settings from this repo to this machine, and makes Toshy load
# the blocks in toshy/. One way (repo -> machine) for settings: changes made in a
# GUI are overwritten, not captured.
# The reasons behind each value are in README.md.
#
#   gnome/apply.sh          apply
#   gnome/apply.sh --check  only show differences (exits 1 if there are any)
set -euo pipefail

case "${1:-}" in
  "") check= ;;
  --check) check=1 ;;
  *) echo "Usage: $0 [--check]" >&2; exit 2 ;;
esac

if [[ ${XDG_CURRENT_DESKTOP:-} != *GNOME* ]]; then
  echo "Not a GNOME desktop session, nothing to do." >&2
  exit 2
fi

failed=0

# setting SCHEMA KEY VALUE, with VALUE written the way `gsettings get` prints it
setting() {
  local have
  if ! have=$(gsettings get "$1" "$2" 2>/dev/null); then
    echo "missing: $1 $2 (is the extension installed?)"
    failed=1
  elif [[ $have != "$3" ]]; then
    if [[ $check ]]; then
      echo "differs: $1 $2 is $have, repo has $3"
      failed=1
    else
      gsettings set "$1" "$2" "$3"
      echo "set: $1 $2 $3"
    fi
  fi
}

# Keyboard layout and window buttons
setting org.gnome.desktop.input-sources sources "[('xkb', 'us+mac')]"
setting org.gnome.desktop.wm.preferences button-layout "'close,minimize,maximize:'"

# Dock
S=org.gnome.shell.extensions.dash-to-dock
setting $S dock-position "'BOTTOM'"
setting $S dock-fixed false
setting $S autohide true
setting $S intellihide true
setting $S intellihide-mode "'ALL_WINDOWS'"
setting $S extend-height false
setting $S always-center-icons true

# Trackpad
S=org.gnome.desktop.peripherals.touchpad
setting $S tap-to-click true
setting $S tap-and-drag false
setting $S click-method "'fingers'"
setting org.gnome.desktop.wm.preferences mouse-button-modifier "''"

# Tiling shortcuts
S=org.gnome.shell.extensions.tiling-assistant
setting $S tile-left-half "['<Super>Left', '<Super>KP_4', '<Super><Alt>Left']"
setting $S tile-right-half "['<Super>Right', '<Super>KP_6', '<Super><Alt>Right']"
setting $S tile-top-half "['<Super>KP_8', '<Super><Alt>Up']"
setting $S tile-bottom-half "['<Super>KP_2', '<Super><Alt>Down']"
setting $S tile-maximize "['<Super>Up', '<Super>KP_5', '<Super><Alt>Return']"
setting $S tile-topleft-quarter "['<Super>KP_7', '<Super><Alt>u']"
setting $S tile-topright-quarter "['<Super>KP_9', '<Super><Alt>i']"
setting $S tile-bottomleft-quarter "['<Super>KP_1', '<Super><Alt>j']"
setting $S tile-bottomright-quarter "['<Super>KP_3', '<Super><Alt>k']"
setting $S center-window "['<Super><Alt>c']"

# Tiling behaviour
setting $S enable-tiling-popup false
setting $S disable-tile-groups true
setting $S enable-raise-tile-group false

# Move to other display, and shortcuts that would clash with tiling
S=org.gnome.desktop.wm.keybindings
setting $S move-to-monitor-left "['<Super><Shift>Left', '<Super><Alt><Control>Left']"
setting $S move-to-monitor-right "['<Super><Shift>Right', '<Super><Alt><Control>Right']"
setting $S switch-to-workspace-left "['<Super>Page_Up', '<Super>KP_Prior', '<Control><Alt>Left']"
setting $S switch-to-workspace-right "['<Super>Page_Down', '<Super>KP_Next', '<Control><Alt>Right']"
setting org.gnome.shell.keybindings shift-overview-up "@as []"
setting org.gnome.shell.keybindings shift-overview-down "@as []"

python3 "$(dirname "$0")/toshy_blocks.py" ${check:+--check} || failed=1

if [[ $check && $failed == 0 ]]; then
  echo "No differences."
fi
exit $failed
