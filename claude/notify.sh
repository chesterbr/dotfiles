#!/usr/bin/env bash
# Claude Code sound notification: one sound for "Claude needs me", same on every machine.
# Called by the Stop, StopFailure and Notification hooks in claude/settings.json.
# To change the sound, replace claude/sounds/attention.wav.
sound="$(cd "$(dirname "$0")" && pwd)/sounds/attention.wav"

for player in afplay pw-play paplay aplay; do   # afplay is macOS; the rest are Linux
  if command -v "$player" >/dev/null 2>&1; then
    "$player" "$sound" >/dev/null 2>&1
    exit 0
  fi
done
