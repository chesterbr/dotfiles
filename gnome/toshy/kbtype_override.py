
keyboards_UserCustom_dct = {
    # Add your keyboard device here if its type is misidentified.
    # Valid types to map device to: Apple, Windows, IBM, Chromebook (case sensitive)
    # Example:
    'My Keyboard Device Name': 'Apple',

    # Ergodox EZ (QMK layout already puts Cmd/Super in the Mac position, next to
    # the thumb cluster). Without this it falls through to the 'Windows' default,
    # which swaps Alt<->Super and flips Cmd/Option. Exact match, not regex, so
    # both device names it exposes are listed.
    'ZSA Technology Labs Ergodox EZ': 'Apple',
    'ZSA Technology Labs Ergodox EZ Keyboard': 'Apple',
}

