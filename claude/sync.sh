#!/usr/bin/env bash
set -Eeuo pipefail

# Auto-sync these dotfiles across machines (work mac + personal mac/linux).
#
# Wired as Claude Code hooks in claude/settings.json (sessions fire on every machine):
#   SessionStart -> sync.sh push    (pull latest ff-only, then push local commits)
#   SessionStart -> sync.sh alerts  (print the problems earlier runs recorded, so the session raises them)
#   SessionEnd   -> sync.sh commit  (commit tracked changes; fast, before the hook is killed)
#
# push and commit run as async hooks, so nobody sees their output: anything that needs a human goes
# through alert(), which also records it for the next session start to show.
#
# This repo is PUBLIC on purpose (keeps secrets out of config). Guards:
#   - commit stages TRACKED files only (git add -u), never `-A`: new/untracked files are
#     never auto-published; opt them in with a manual `git add`.
#   - a secret scan aborts the commit if a key/token slips into a tracked file.
#   - *.local / *.local.* are gitignored everywhere as machine-specific escape hatches.
#   - before pushing, outgoing commits go through the privacy check (claude/sync_privacy_check.py,
#     rules in claude/references/sync-privacy.md); a flag or an unavailable check skips the push.

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"   # .../dotfiles
LOG="$HOME/.cache/dotfiles-sync.log"
ALERTS="$HOME/.cache/dotfiles-sync-alerts"
MODE="${1:-}"

# The privacy check runs headless Claude, whose own session hooks would call back into this script.
[ -n "${CLAUDE_SYNC_CLASSIFIER:-}" ] && exit 0

alert() {
  echo "dotfiles: $*" >&2
  mkdir -p "$(dirname "$ALERTS")"
  echo "$(date '+%Y-%m-%d %H:%M') sync.sh $MODE: $*" >> "$ALERTS"
}

# Without this, an unexpected failure (set -e) would end a hook run without a trace.
trap 'alert "failed unexpectedly at line $LINENO (exit $?), see $LOG"' ERR

# Scan staged changes; non-zero => a likely secret is present. Prefer gitleaks (fast,
# comprehensive); fall back to a high-signal grep if it isn't installed.
secret_scan() {
  cd "$REPO_DIR"
  if command -v gitleaks >/dev/null 2>&1; then
    local rc=0
    gitleaks git --staged --no-banner --redact . >/dev/null 2>&1 || rc=$?
    case "$rc" in 0) return 0 ;; 1) return 1 ;; *) : ;; esac   # other rc = gitleaks error -> grep fallback
  fi
  git diff --cached | grep -Eq \
    -e '-----BEGIN [A-Z ]*PRIVATE KEY-----' -e 'AKIA[0-9A-Z]{16}' \
    -e 'xox[baprs]-[0-9A-Za-z-]{10,}' -e 'gh[pousr]_[0-9A-Za-z]{20,}' \
    -e 'github_pat_[0-9A-Za-z_]{20,}' && return 1 || return 0
}

# A machine opts out of automatic commits and pushes with "env": {"DOTFILES_SYNC": "pull-only"}
# in its ~/.claude/settings.overrides.json; it still pulls and regenerates its settings.
pull_only() { [ "${DOTFILES_SYNC:-}" = "pull-only" ]; }

commit() {
  pull_only && return 0
  cd "$REPO_DIR"
  git add -u                                    # tracked files only, never -A
  if git diff --cached --quiet; then
    echo "dotfiles: no tracked changes to commit."
    return 0
  fi
  if ! secret_scan; then
    git reset -q
    alert "commit ABORTED - possible secret in tracked changes. Inspect 'git diff', fix, commit by hand."
    return 0   # already alerted; a non-zero return would fire the ERR trap as well
  fi
  git commit -q -m "dotfiles backup $(date '+%Y-%m-%d %H:%M')"
  echo "dotfiles: committed tracked changes."
}

push() {   # SessionStart: integrate other machines first, then publish
  cd "$REPO_DIR"
  local before
  before="$(git rev-parse HEAD)"
  if ! git pull --ff-only -q; then
    if git merge-base HEAD @{u} >/dev/null 2>&1; then
      alert "pull is NOT fast-forward (diverged from another machine). Reconcile by hand with 'git pull' (merge) in $REPO_DIR; push skipped."
    else
      alert "this checkout and the remote share NO history (the remote was rewritten). Run '$0 recover', then reapply local-only changes by hand. Push skipped."
    fi
    return 0
  fi
  # Commits pushed from elsewhere (another machine, a cloud session) skipped this machine's check
  # and are already public: check them anyway and log a flag for the next privacy audit.
  if [ "$before" != "$(git rev-parse HEAD)" ]; then
    git diff "$before"..HEAD | python3 "$REPO_DIR/claude/sync_privacy_check.py" diff \
      || alert "incoming commits flagged by the privacy check ($before..$(git rev-parse --short HEAD), already public, details in $LOG): fix and push a correction."
  fi
  python3 "$REPO_DIR/claude/apply_settings.py" || alert "Claude settings not regenerated (details in $LOG)."
  pull_only && return 0
  if [ -n "$(git log --oneline @{u}..HEAD)" ]; then
    local rc=0
    git diff @{u}..HEAD | python3 "$REPO_DIR/claude/sync_privacy_check.py" diff || rc=$?
    if [ "$rc" -ne 0 ]; then
      alert "push skipped by the privacy check (details in $LOG). Fix it, then fold the fix into the unpushed commits with 'git reset --soft @{u}' and commit again."
      return 0
    fi
  fi
  git push -q || alert "push failed (details in $LOG)."
}

# SessionStart (synchronous): its stdout goes into the session's context, so Claude raises it.
# Cleared once shown; a problem that persists is recorded again by the next push run.
alerts() {
  [ -s "$ALERTS" ] || return 0
  echo "Dotfiles auto-sync (claude/sync.sh) hit problems since the last session start. Tell the user:"
  cat "$ALERTS"
  rm -f "$ALERTS"
}

# The remote history was rewritten (e.g. to scrub content): park this checkout, then follow the remote.
# Never run from a hook: the old history may hold what the rewrite removed, so it must not be pushed,
# and reapplying local-only changes needs a human to judge each one.
recover() {
  cd "$REPO_DIR"
  git fetch -q
  if git merge-base HEAD @{u} >/dev/null 2>&1; then
    echo "dotfiles: history is shared with the remote, nothing to recover." >&2
    return 1
  fi
  local stamp branch patch
  stamp="$(date '+%Y%m%d-%H%M%S')"
  branch="backup/pre-recover-$stamp"
  patch="$HOME/.cache/dotfiles-recover-$stamp.patch"
  mkdir -p "$(dirname "$patch")"
  git diff --binary HEAD > "$patch"             # uncommitted work, staged or not
  git branch "$branch" HEAD
  git reset -q --hard @{u}
  echo "dotfiles: old history kept in local branch '$branch' (NEVER push it)."
  echo "dotfiles: uncommitted changes saved to $patch"
  echo "dotfiles: now on $(git rev-parse --short HEAD) = remote. Compare with 'git diff $branch HEAD' and reapply only what is generic."
}

case "${1:-}" in
  commit) commit ;;
  alerts) alerts ;;
  recover) recover ;;
  # Hooks get 30s; the privacy check can take longer, so the hook only starts a detached run.
  push)   mkdir -p "$(dirname "$LOG")"; nohup "$0" push-now >>"$LOG" 2>&1 & ;;
  push-now) push ;;
  *) echo "Usage: $0 {commit|push|recover}"; exit 1 ;;
esac
