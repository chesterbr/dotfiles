Tell me this session's cross-session name: the address other Claude sessions use to message it.

Call `ListAgents` (load it with ToolSearch first if it's deferred) and reply with only its first line, e.g. "This session is app-36 [9e7a98]". Don't answer from memory, guess, or suggest `/rename`: the name comes from that tool, and `/clear` doesn't change it.

Also copy only the hex ref from inside the brackets (e.g. `9e7a98`, no brackets or name) to the clipboard, so I can paste it into another session: `pbcopy` on macOS, `wl-copy` or `xclip -selection clipboard` on Linux. Copy it without a trailing newline. If no clipboard tool is available, say so after the line.

If `ListAgents` isn't available, say so plainly.
