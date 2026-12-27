---
name: agent-fanout
description: Run many coding subagents in parallel worktrees that can talk to each other, each delivering its own pushed branch and PR. Use when asked to split a large task across agents, to fan out or parallelize work, to give several subagents their own branches/PRs, or to run a multi-part migration/refactor without file collisions.
---

# Fanning work out to parallel agents

Proven end to end on a 14-PR Rust migration: ten agents, five waves, zero file
collisions, one merged-tree run proving the whole stack builds.

## Decide first

Fan out when the work splits into **3+ tasks that touch disjoint files** and each
is worth its own PR. Do not fan out for: one file, one crate, work where every
task edits the same module, or anything you could finish in a few tool calls.
Never fan out as a way to avoid thinking — the decomposition is the work.

## The four rules that make it safe

1. **One owner per path.** Write an ownership table before spawning: agent →
   branch → directories it may touch. "Only touch your own paths; editing a
   peer's crate is a review reject, even to help." Every collision we avoided
   was avoided by this table, not by luck.
2. **No cross-task dependencies.** No task may import code another task is
   writing in the same wave. Each branch must compile alone. Integration is a
   later wave with its own agent (`rust/06-integration`, `a6`), which is also
   where the shared lockfile is regenerated once.
3. **Conventions frozen in writing.** Pin edition/toolchain/linter settings,
   dependency versions, error vocabulary, naming, PR body shape, and the hard
   rules from the repo (e.g. "no polling loops", "migrations stay compatible").
   Agents that must decide something together get a **topic** to claim.
4. **Gates that do not lie.** State the exact commands. If their CI is dead,
   say so and forbid waiting on it: "CI cannot run; verify locally and say what
   you did not verify."

## Base branch and stacking

Children in worktrees start from the parent commit, so a wave cannot depend on a
wave that has not merged. Two workable options:

- **Merge the stack into your own branch** before changing anything:
  `git merge origin/<each prior branch>` then do one commit of new work. The PR
  diff then contains the whole stack — mark it **draft** and say in the body
  "stacked on #7–#20, only the last commit is new".
- **One integration branch** that merges everything and carries the single
  regenerated lockfile. Downstream PRs open against `main` and stay drafts.

Tell every agent both, and tell it never to push to `main`, never force-push,
and never touch another branch.

## The message bus (agents that can talk)

Children cannot message each other directly, so give them a **file bus outside
every worktree**. Copy `scripts/coord` from this skill to a stable path, e.g.
`~/.t3/coord/<project>-waveN/bin/coord`, and set `COORD_ROOT` to that directory.

```
coord board | status | owners
coord claim <agent> <topic>          # atomic mkdir; exactly one winner
coord decide <agent> "<one line>"    # append to board
coord post <agent> <peer|all> "<msg>"# inbox message
coord read <agent>                   # print + archive own inbox
coord question <agent> <topic> "<q>" # shared question thread
coord answer   <agent> <topic> "<a>"
coord show <topic>
coord waitfor <topic> [seconds]      # block until a peer claims it
coord ship <agent> <url> <sha> [branch]  # validate PR repo/base/head + record it
coord check-own <agent> <pr-url|number|branch>  # PR files vs owners.tsv globs
```

Also create `$COORD_ROOT/config` (`repo=owner/repo`, `base=main`) and a
machine-readable `$COORD_ROOT/owners.tsv` (`agent<TAB>branch<TAB>globs`, see
`owners-template.tsv`). `coord ship` rejects a PR from the wrong repo, against
the wrong base, or whose head does not match the given sha; if `gh` is missing
or offline it records `validation=offline` instead of blocking. `coord status`
lists every owner as `SHIPPED` or `PENDING`. `coord check-own` prints
`VIOLATION <path> (owned by ...|no owner)` and exits non-zero on any violation.

Seed the board (`board-template.md`) with: mission, ownership table, fixed
conventions, dependency pins, the topic table, gates, and PR rules. Give each
agent three commands to run before anything else: read the board, read its
inbox, claim its topic. Critical-path topics get an explicit instruction to
publish the moment they know, not when they finish.

## Brief template

Use `brief-template.md`. Every brief must contain, in this order: who the agent
is and that peers work in sibling worktrees; the exact board path and the three
first commands; branch name and owned paths; the merge-the-stack step; the
deliverable as bullets with the "ship this, skip that" line; the gate commands
verbatim; the coordination commands for its topic; commit style with a pointer
to `git log --oneline`; exact `gh pr create --repo … --base … --head …` (never
`pull_request_create`, which may target the wrong remote); and the required last
line of its reply: `PR <url>, head <sha>, checks and reviews <state>`.

## Speed and load

Default the children to the fast model with high reasoning unless the user asks
otherwise; never silently upgrade them. On an 8-core machine, **five** agents
building Rust is the ceiling — nine made load average 16.45 and everyone
slowed down. Batch: start a wave, and when a slot frees, resume a queued agent
with `t3_thread_send` (its worktree and edits survive `task_cancel`).

Inside each brief:

- iterate with the narrowest gate (`cargo check -p <crate>`, `pytest path/`,
  `pnpm --filter <pkg>`), `--offline` where possible;
- no repo-wide build, lint or format while peers are running — the parent runs
  it once at the end;
- one heavy feature-gated build at most, at the end, or skipped with a note;
- "any single build over ~2 minutes: stop, move on, report what you could not
  verify";
- ship the smallest green version, one commit, push, PR, stop.

## Your job as parent

1. **Do not trust "gates passed".** Merge every branch into one tree and run
the full gate yourself. Put the project's full gate commands in
`$COORD_ROOT/gate.sh`, then run
`COORD_ROOT=... scripts/final-gate -C <repo> -b <base>` (default branches are
the ones recorded by `coord ship`). It creates a scratch worktree, merges each
branch, stops on conflict naming the branch and files, runs the gate, writes
`$COORD_ROOT/gate.log`, and removes the worktree — it never pushes or merges
into the base branch. Use `-k` / `KEEP_ON_FAIL=1` to keep the tree for
debugging. That is where real defects surfaced: a session token hashed when
better-auth stores it raw; a schema generator that depended on `serde_json`'s
map type and broke under workspace-wide feature unification; a linter rule
that banned every `sleep` while the architecture rule only banned polling; a
lockfile that conflicted on every merge.
2. **Verify claims cheaply.** Run `coord check-own <agent> <pr-url|branch>` to
   diff the PR's file list against `$COORD_ROOT/owners.tsv`; check `coord
   status` for owners still `PENDING`; grep the referenced upstream file the
   agent cited.
3. **Fix small cross-cutting findings yourself** with one commit on the owning
   branch, and say where the evidence is. Do not open a new agent for a
   two-line fix.
4. **Report deviations, not silence.** Fields left neutral, features not
   compiled, guesses avoided — those belong in the PR body and your summary.
5. **Never merge** unless asked; recommend an order instead.

## Failure modes seen (route around them)

- An agent finishes its work but loses the bus and never posts "PR ready" —
  post it for them, or have them write the URL in the final line.
- An agent builds the whole workspace repeatedly "to be safe" and starves the
  machine. Narrow gates fix this.
- PRs opened against the wrong remote (upstream fork) — always pass `--repo`,
  and `coord ship` re-checks repo/base/head (or records `validation=offline`
  when `gh` cannot reach GitHub).
- Report wording that says "verified" when only the crate ran. Ask for the
  exact command and its counts in the final report.
