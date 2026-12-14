<!--
  GitHub stacked pull requests - general reference. Imported from CLAUDE.md.
  General/cross-project; keep free of employer-specific detail.
-->

# GitHub stacked pull requests

GitHub has a **native** stacked-PR feature. (Do not claim it doesn't - corrected 2026-09
after I wrongly asserted "no native stack.") A stack = 2+ PRs in one repo where the bottom
targets the default branch and each subsequent PR targets the branch below it. The
foundation is still ordinary base branches; the native layer adds:

- **UI:** a stack icon + layer number per PR, a "stack map" in the merge box with one-click
  navigation between layers, and a "Preview stack" banner on stackable PRs.
- **`gh stack`** CLI extension to create/link a managed stack.
- **Auto-retarget + cascading rebase on merge:** merging the bottom PR automatically
  **rebases** the remaining branches so the next one targets the default branch.

Key facts to keep straight:

- **Merging is bottom-up, one commit per PR.** Merging a PR (top PR = whole stack) brings every
  unmerged PR below it; history is the same as merging each one individually. The web merge box,
  `gh stack merge` and the API (`POST .../pulls/{n}/merge-async`, the only API that merges
  stacks) all go through the same server-side stack merge.
- **Atomic only without a merge queue.** With no queue, the merge set lands in one all-or-nothing
  operation. With a queue on the base branch, the queue "overrides everything": each PR becomes
  its own queue entry, the queue picks the merge method, and PRs "may merge in separate groups".
  So **no single combined merge or deploy** either way. One atomic deploy needs a single PR.
- **Stacks in a merge queue (checked 2026-12-14).** Docs: entries are added in order; ejecting
  one ejects every PR above it; a merge group may exceed its max size by 50% to keep a stack
  together. Known bug (gh-stack Discussion #223, labelled `bug`, no fix or staff reply as of
  2026-12-09): with squash, a stack deeper than the queue's max entries per group gets its upper
  layers removed within minutes, the first as `invalid_merge_commit`, the rest as
  `stack_out_of_order`. Hit it on 2026-12-14 with 6 layers and a max of 3: the bottom 2 stayed,
  the top 4 were ejected. Workaround that works: let the lower layers merge, wait for GitHub to
  restack, then enqueue the rest (in rounds no deeper than the group max). Re-enqueueing an
  ejected child while its parent is still unmerged doesn't work.
- Same-repo only (no cross-fork stacks); available in CLI/web/mobile/API; **not** GitHub
  Desktop; CI/checks and rules apply to each layer independently.
- A stack's real payoff is **review/authoring** (each PR's diff shows only its own changes,
  and you can open the child before the parent merges), not deployment.

## Deciding (2026-10-28)

Make a stacked PR native without asking me. Two reasons, either enough: every layer is held to
the trunk's review rules (below), and a native stack keeps open the option of merging the whole
stack in one go (still bottom-up, one merge per PR; with a merge queue, see the bug above) when
the chance comes up. Adopt existing
branches with `gh stack init <parent-branch> <child-branch>`, then `gh stack submit --auto`. If
`gh stack` is missing, install it (`gh extension install github/gh-stack`).

Timing: `gh stack submit` pushes every branch in the stack, so decide early but set the stack up
late, once the code is unlikely to change from our own work or bot reviews (e.g. right before
marking the child ready for review). Until then it stays a plain `--base <parent-branch>` PR.

## Rules enforcement

Every layer of a native stack is evaluated against the rules of the stack's **trunk** (usually
`main`): required reviews, CODEOWNERS and status checks, as if it targeted the trunk directly. A
plain base-branch stack gets the rules of the child's actual target (a feature branch, often
none), so a child can look "approved" on a single review it would fail on the trunk. That
enforcement is the main reason to make a stack native.

## Caveat vs my git rules (decided 2026-10-20)

The native managed stack's auto-restack **rebases** child branches, which runs against my rule
that pushed branches aren't rebased. I accept it as a deliberate exception: **default to a
native stack** for stacked PRs, and let GitHub restack its branches. The exception covers only
GitHub's own restack of a native stack; I still never rebase or force-push by hand, and a plain
base-branch stack (if I ever use one) is still reconciled with a **merge** after the parent
merges. Merge bottom-up, one PR at a time: merging a higher layer also merges every unmerged
layer below it, so only do that when I explicitly want the whole stack in.
