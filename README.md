# agent-fanout

A skill for running many coding subagents in parallel git worktrees, each on
its own branch and PR, with a shared file-based message bus and parent-side
verification gates.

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

## Install

Copy this directory to your agent skills folder, for example:

```sh
cp -R agent-fanout ~/.agents/skills/agent-fanout
```

Then set up a bus outside every worktree:

```sh
export COORD_ROOT=~/.t3/coord/<project>-wave1
mkdir -p "$COORD_ROOT/bin" "$COORD_ROOT/shipped" "$COORD_ROOT/claims" \
         "$COORD_ROOT/inbox" "$COORD_ROOT/answers"
cp scripts/coord scripts/final-gate "$COORD_ROOT/bin/"
cp board-template.md "$COORD_ROOT/board.md"
cp owners-template.tsv "$COORD_ROOT/owners.tsv"
printf 'repo=owner/repo\nbase=main\n' > "$COORD_ROOT/config"
```

Fill the board and ownership table, write `$COORD_ROOT/gate.sh` with the full
gate commands, then spawn agents using `brief-template.md`.

## Links

- `SKILL.md` for the full workflow.
- `coord` usage: run it with no arguments.
- `final-gate` usage: `COORD_ROOT=... final-gate -h`.
