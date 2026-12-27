# Task brief template

Fill every `<>`. A brief that a stranger could not start from is a brief that
will come back with questions — or with the wrong PR.

---

You are agent **<agent-name>** in a <N>-agent parallel effort on <project>. Your
cwd is your own git worktree at `<base ref>`; <N-1> peers work in sibling
worktrees at the same commit.

Read first, before any coding:

1. `<repo rules file>` — the rules you must obey.
2. `export COORD_ROOT=<bus dir>` then `$COORD_ROOT/bin/coord board` and
   `$COORD_ROOT/bin/coord read <agent-name>`.
3. `$COORD_ROOT/bin/coord claim <agent-name> <topic>`.

Branch: `<branch>`. You own exactly `<paths>`. Nothing else — no root manifest,
no peer package, no shared fixtures.

Start by merging the prior work so the tree builds:

```
git fetch origin
git merge origin/<prior branches...>        # or origin/<integration-branch>
```

<Context: what exists today, where the real source of truth for the behaviour
is (file:line), and what this task replaces or adds. Name the files to read.>

Deliver <package>:

1. <the smallest useful thing, with the property that must hold>
2. <the next thing, phrased as behaviour, not as code>
3. <tests: what must be deterministic and offline, what may be skipped and how
   it is run by hand>
4. <what is explicitly out of scope, and why it waits>

<Guardrail specific to this task: do not guess a hash, do not invent a table, do
not fork a shared type, do not change a schema, do not add a network call.>

Gates — <"CI runs normally" or "CI is dead: <reason>; never wait for it">:

```
<exact commands, narrow first>
```

Baseline on the merged tree: <numbers>; never lower it. While iterating, use only
the narrow gate for your package; the parent runs the full gate after every
branch lands. Any single build over ~2 minutes: stop, move on, and report what
you could not verify.

Coordination: publish your decision as
`coord decide <agent-name> "<topic>: <one line>"` and
`coord post <agent-name> all "<one line>"`; answer peers with
`coord answer <agent-name> <topic> "<text>"`. The machine-readable copy of
your ownership is row `<agent-name>` in `$COORD_ROOT/owners.tsv`; the parent
runs `coord check-own <agent-name> <pr>` against it.

Commit with a plain imperative subject matching repo history
(`git log --oneline`), e.g. `<An example subject>`. Then
`git push -u origin <branch>` and open a **draft** PR:
`gh pr create --repo <owner/repo> --base <base> --head <branch> --draft --title "..."
--body-file <file>`. Never push to `<base>`, never force-push, never use
`pull_request_create`, never watch or merge.

Body: `## What`, `## Why`, `## Changes` (≤8 bullets), `## Risk`, `## Tested`,
under ~350 words, saying what you did not verify and (if stacked) that prior
branches appear in the diff.

Then `coord post <agent-name> all "PR ready: <url> branch <branch> head <sha>"`
and record it for the gate:
`coord ship <agent-name> <full pr url> <head sha> <branch>`.

Ship the smallest green version — one commit, push, PR, stop. No gold-plating.

Reply with two short parts: what landed, and the last line
`PR <full url>, head <sha>, checks and reviews <state>`.
