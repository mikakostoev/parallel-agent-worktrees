# <Project> — parallel agents, wave <N>

Read this first. Append, never rewrite history. Earlier waves' boards live beside
this one; read them for conventions, write only here.

Bus: `export COORD_ROOT=<dir>` and `<dir>/bin/coord`. Every cross-agent decision
goes through it; this file is the only source of truth for shared conventions.

Bus config `<dir>/config` (key=value, used by `coord ship` / `check-own` and
`final-gate`):

```
repo=<owner/repo>
base=<base branch>
```

The machine-readable ownership table `<dir>/owners.tsv` (`agent<TAB>branch<TAB>
comma-separated globs`, see `owners-template.tsv`) must mirror the Ownership
table below; `coord check-own` and `coord status` read it.

## Mission

<one paragraph: what this wave delivers, and what it deliberately does not>

## Fixed conventions (do not re-litigate; ask a question if one is wrong)

- <toolchain / edition / language level / package manager>
- <dependency pins, exact versions>
- <naming rules: packages, directories, modules>
- <error vocabulary and where it lives>
- <the repo's hard rules, quoted: no polling, migrations compatible, prompts in
  their own files, and so on>
- No cross-task dependencies in this wave. Each branch compiles alone.
- Tests are deterministic and offline; anything needing a service is skipped by
  default with a printed command to run it.

## Ownership

Only touch your own paths. If you need a change in someone else's area, post it
to their inbox and continue without it.

| Agent | Branch | Owns |
|---|---|---|
| <agent-1> | `<branch-1>` | `<path/glob>` |
| <agent-2> | `<branch-2>` | `<path/glob>` |

No root manifest edits if the workspace globs its members (`members = ["crates/*"]`).
No committed lockfile unless you are the agent that owns the integration branch.

## Topics to coordinate

Claim before deciding; publish the decision as one line, then announce it.

| Topic | Owner | What must be fixed |
|---|---|---|
| `<topic-a>` | `<agent>` | <the shape a peer will consume> |
| `<topic-b>` | `<agent>` | <...> |

If a peer is blocked on your topic, message that peer the moment you know,
not when you finish.

## Base and stacking

Merge the prior wave into your branch first:

```
git fetch origin
git merge origin/<prior-branch-1> origin/<prior-branch-2> ...
```

If an integration branch exists, merge that instead. The PR diff will contain
the whole stack: open it as a **draft** and say so in the body.

## Gates

```
<exact commands, including any environment workaround>
```

<baseline numbers from the merged tree, e.g. "197 passed / 8 ignored; never
lower it">. CI status: <runs normally | dead, reason>. If CI cannot run, nobody
waits on checks, retries them, or watches a PR.

While iterating, use only the narrowest gate for your own package. The parent
runs the full gate once, after every branch lands, from `<dir>/gate.sh`
(executable script of full-gate commands) via
`COORD_ROOT=<dir> final-gate -C <repo>`: it merges all shipped branches in a
scratch worktree, stops on conflict naming the branch and files, runs the gate,
writes `<dir>/gate.log`, and never pushes or merges into `<base>`.

## Pull requests

`gh pr create --repo <owner/repo> --base <base> --head <branch> --draft`

- Never push to `<base>`, never force-push, never target another remote.
- Never use a tool that guesses the repository (`pull_request_create`), never
  watch or merge.
- Body: `## What`, `## Why`, `## Changes` (≤8 bullets), `## Risk`, `## Tested`;
  under ~350 words; state what you did not verify.

When the PR exists:
`coord ship <you> <full pr url> <head sha> <branch>` (validates repo/base/head
against config; records `validation=offline` if `gh` cannot be reached), then
`coord post <you> all "PR ready: <url> branch <branch> head <sha>"`. The parent
checks ownership with `coord check-own <you> <pr-url|branch>`.
