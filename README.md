# parallel-agent-worktrees

A skill (internal name: `agent-fanout`) for running many coding subagents in
parallel git worktrees: each owns disjoint paths, works on its own branch, and
delivers its own PR, coordinated through a shared file-based message bus. The
parent verifies the merged tree before trusting any branch.

Proven on a 14-PR Rust migration: ten agents, five waves, zero file collisions,
one merged-tree run proving the whole stack builds.

## Contents

- `SKILL.md` — the guide: when to fan out, ownership rules, stacking, bus, parent checklist, known failure modes.
- `brief-template.md` — template for each agent's task brief.
- `board-template.md` — template for the shared `$COORD_ROOT/board.md`.
- `owners-template.tsv` — machine-readable ownership table (`agent<TAB>branch<TAB>globs`).
- `scripts/coord` — POSIX sh message bus: `claim`, `post`, `read`, `decide`,
  `question`, `answer`, `ship` (validates PR repo/base/head), `check-own`
  (PR files vs ownership globs), `status`.
- `scripts/final-gate` — parent-side check: merges every shipped branch into a
  scratch worktree, runs `$COORD_ROOT/gate.sh` once, logs to `gate.log`, never
  pushes or merges into the base branch.
- `examples/config.example` — `$COORD_ROOT/config` template (`repo`, `base`).
- `examples/gate.example.sh` — `$COORD_ROOT/gate.sh` template.
- `LICENSE` — MIT.

## Install

Copy this directory to your agent skills folder, for example:

```sh
cp -R . ~/.agents/skills/agent-fanout
```

Then set up a bus outside every worktree:

```sh
export COORD_ROOT=~/.t3/coord/<project>-wave1
mkdir -p "$COORD_ROOT/bin" "$COORD_ROOT/shipped" "$COORD_ROOT/claims" \
         "$COORD_ROOT/inbox" "$COORD_ROOT/answers"
cp scripts/coord scripts/final-gate "$COORD_ROOT/bin/"
cp board-template.md "$COORD_ROOT/board.md"
cp owners-template.tsv "$COORD_ROOT/owners.tsv"
cp examples/config.example "$COORD_ROOT/config"
cp examples/gate.example.sh "$COORD_ROOT/gate.sh"
```

Fill the board, config and ownership table with your project's values, edit
`$COORD_ROOT/gate.sh` to the full gate commands, then spawn agents using
`brief-template.md`.

## Parent workflow

1. Write the board, ownership table, config and gate script.
2. Spawn agents (fast model with high reasoning unless asked otherwise; on
   8 cores keep at most ~5 heavy builds in flight).
3. For each PR, run `coord ship <agent> <pr-url> <sha> <branch>` and
   `coord check-own <agent> <pr-url|branch>`.
4. Run `COORD_ROOT=... final-gate -C <repo>` to merge every branch into one
   scratch worktree and run the full gate.
5. Recommend a merge order; never merge unless asked.

## Links

- `SKILL.md` for the full workflow and failure modes.
- `coord` usage: run it with no arguments.
- `final-gate` usage: `COORD_ROOT=... final-gate -h`.
