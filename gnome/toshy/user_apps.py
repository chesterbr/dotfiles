

# Ctrl+Option+Left/Right twice in the same direction moves the window to the
# display on that side. Toshy can't see where a window is, so it remembers the
# last half each window was sent to. Without a window id, it just tiles.
_last_half_by_window = {}

def _focused_window_id():
    try:
        out = subprocess.run(
            ['gdbus', 'call', '--session', '--dest', 'org.gnome.Shell',
             '--object-path', '/org/gnome/Shell/Extensions/WindowsExt',
             '--method', 'org.gnome.Shell.Extensions.WindowsExt.FocusID'],
            capture_output=True, text=True, timeout=0.5, check=True).stdout
    except (OSError, subprocess.SubprocessError):
        return None
    window_id = out.strip("(),'\n")
    return window_id or None

def tile_half(side):
    def _tile_half():
        window_id = _focused_window_id()
        if window_id and _last_half_by_window.get(window_id) == side:
            # Re-tile on the new display: a half only refits if it changes,
            # so go through the other one. Same result if there's no display.
            other = "Left" if side == "Right" else "Right"
            return [C("Super-Alt-C-" + side), sleep(0.2),
                    C("Super-Alt-" + other), sleep(0.1),
                    C("Super-Alt-" + side)]
        _last_half_by_window[window_id] = side
        return C("Super-Alt-" + side)
    return _tile_half

def tile_other(combo):
    """Any other tiling shortcut makes the window forget its half."""
    def _tile_other():
        _last_half_by_window.pop(_focused_window_id(), None)
        return C(combo)
    return _tile_other


keymap("User hardware keys", {
    # PUT UNIVERSAL REMAPS FOR HARDWARE KEYS HERE
    # KEYMAP WILL BE ACTIVE IN ALL DESKTOP ENVIRONMENTS/DISTROS

    # Magnet-style window tiling (physical Ctrl+Option+arrow / +Return).
    # Must live here: this slice is evaluated before "GenGUI overrides: Ubuntu",
    # which would otherwise match Super-Left/Right and rewrite them to a
    # workspace switch (with Alt still held, landing on no GNOME binding).
    # GUI apps  - Ctrl is modmapped to Super, so pass the combo through intact.
    C("Super-Alt-Left"):        tile_half("Left"),                  # Tile left half
    C("Super-Alt-Right"):       tile_half("Right"),                 # Tile right half
    C("Super-Alt-Up"):          tile_other("Super-Alt-Up"),         # Tile top half
    C("Super-Alt-Down"):        tile_other("Super-Alt-Down"),       # Tile bottom half
    C("Super-Alt-U"):           tile_other("Super-Alt-U"),
    C("Super-Alt-I"):           tile_other("Super-Alt-I"),
    C("Super-Alt-J"):           tile_other("Super-Alt-J"),
    C("Super-Alt-K"):           tile_other("Super-Alt-K"),
    C("Super-Alt-C"):           tile_other("Super-Alt-C"),
    C("Super-Alt-Enter"):       tile_other("Super-Alt-Enter"),
    # Terminals - GUI modmap is disabled there, so Ctrl arrives as Ctrl.
    C("LC-Alt-Left"):           tile_half("Left"),                  # Tile left half
    C("LC-Alt-Right"):          tile_half("Right"),                 # Tile right half
    C("LC-Alt-Up"):             tile_other("Super-Alt-Up"),         # Tile top half
    C("LC-Alt-Down"):           tile_other("Super-Alt-Down"),       # Tile bottom half
    C("LC-Alt-U"):              tile_other("Super-Alt-U"),          # Tile top-left quarter
    C("LC-Alt-I"):              tile_other("Super-Alt-I"),          # Tile top-right quarter
    C("LC-Alt-J"):              tile_other("Super-Alt-J"),          # Tile bottom-left quarter
    C("LC-Alt-K"):              tile_other("Super-Alt-K"),          # Tile bottom-right quarter
    C("LC-Alt-C"):              tile_other("Super-Alt-C"),          # Center window
    C("LC-Alt-Enter"):          tile_other("Super-Alt-Enter"),      # Maximize
    # Move to next display (physical Ctrl+Option+Cmd+arrow). Cmd is RC here.
    C("LC-Alt-RC-Left"):        C("Super-Alt-C-Left"),      # Move to left display
    C("LC-Alt-RC-Right"):       C("Super-Alt-C-Right"),     # Move to right display

}, when = lambda ctx:
    cnfg.screen_has_focus and
    not ctx_app_is_remote
)


# Left Option types accents/symbols in Ghostty too. Toshy's built-in "Level3 via
# Left Alt" overlay skips all terminals; this extends it to Ghostty only.
try:
    setup_level3_combos_via_left_alt(
        when = lambda ctx:
            ctx_ovl_level3_left_alt and
            cnfg.screen_has_focus and
            hmp_is_term_ghostty(ctx)
    )
except NameError:
    pass

# Ghostty fullscreen on Cmd+Return, as on macOS. Ghostty can't tell Cmd from
# Ctrl (both arrive as ctrl), so send Cmd as a chord that ghostty/config binds.
keymap("User overrides: Ghostty fullscreen", {
    C("RC-Enter"):              C("C-Alt-Shift-Enter"),     # Toggle fullscreen
}, when = lambda ctx:
    cnfg.screen_has_focus and
    hmp_is_term_ghostty(ctx)
)

# Physical Ctrl+D in VSCode. "General GUI" turns it into Delete, so it never
# reaches the integrated terminal as EOF. In the editor it now acts like Cmd+D.
keymap("User overrides: VSCode terminal", {
    C("Super-d"):               C("C-d"),                   # EOF in the integrated terminal
}, when = lambda ctx:
    cnfg.screen_has_focus and
    hmp_is_vscode(ctx)
)

