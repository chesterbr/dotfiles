#!/usr/bin/env python3
"""Make the installed Toshy config load the blocks in toshy/*.py: between each
matching pair of SLICE_MARK comments goes one line that runs the file through the
~/.config/toshy-blocks symlink (created by ./install). Run through apply.sh;
--check only shows differences."""

import difflib
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

BLOCKS = Path(__file__).resolve().parent / "toshy"
CONFIG = Path.home() / ".config/toshy/toshy_config.py"
LINK = Path.home() / ".config/toshy-blocks"


def main():
    check = "--check" in sys.argv[1:]
    if not CONFIG.exists():
        sys.exit(f"missing: {CONFIG} (install Toshy first)")
    if LINK.resolve() != BLOCKS:
        sys.exit(f"missing: {LINK} symlink to {BLOCKS} (run ./install)")

    old = text = CONFIG.read_text()
    for block in sorted(BLOCKS.glob("*.py")):
        name = block.stem
        pattern = re.compile(
            rf"(^###  SLICE_MARK_START: {name} .*\n)((?s:.*?))(?=^###  SLICE_MARK_END: {name} )",
            re.MULTILINE,
        )
        match = pattern.search(text)
        if not match:
            sys.exit(f"missing: SLICE_MARK {name} in {CONFIG}")
        compile(block.read_text(), str(block), "exec")
        path = f'os.path.expanduser("~/.config/toshy-blocks/{block.name}")'
        want = f'\nexec(compile(open({path}).read(), {path}, "exec"))\n\n'
        if match[2] == want:
            continue
        if check:
            print(f"differs: Toshy block {name}")
            sys.stdout.writelines(difflib.unified_diff(
                match[2].splitlines(True), want.splitlines(True),
                "installed", f"repo ({block.name})"))
        else:
            print(f"set: Toshy block {name}")
        text = text[:match.start(2)] + want + text[match.end(2):]

    if text == old:
        return
    if check:
        sys.exit(1)

    compile(text, str(CONFIG), "exec")  # don't install a config that can't load
    shutil.copy2(CONFIG, f"{CONFIG}.bak-{time.strftime('%Y%m%d-%H%M%S')}")
    CONFIG.write_text(text)
    subprocess.run(["systemctl", "--user", "restart", "toshy-config.service"], check=True)


main()
