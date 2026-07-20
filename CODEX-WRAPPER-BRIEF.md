Codex Wrapper Brief — running a Codex worker inside the bus workflow
Audience: the agent session tasked with folding these changes into
`WORKFLOW-TEMPLATE.md`, `HOW-TO-USE.md`, `bus/README.md`, and the template
skeletons. Read this whole brief first, then apply the edits in §4. Ryan
reviews the diff before it merges.
Goal: let a Codex CLI subscription do implementation work as a bus worker
without weakening any gate. Codex driven directly in its own terminal
fails this workflow for two structural reasons: it has no `/loop` (no timer,
no re-injected cycle checklist), and its bus discipline lives only in decaying
conversation memory — it forgets to post. The fix is not a better prompt; it
is a harness. A Claude Code worker session owns the loop and the entire bus
protocol, and shells out to Codex for the implementation labor.
---
1. Background — the design in one paragraph
The reliability of the existing workers comes from the harness, not the model:
`/loop` re-fires the full cycle checklist every 10 minutes, so the protocol
arrives fresh with every wake-up. The Codex wrapper reuses exactly that. A
normal Claude worker (cheap model — it does protocol, verification, and
packet assembly, not coding) runs the standard launch card and BOOTSTRAP flow.
The only difference is in its packet: you do not implement code yourself;
delegate each row to `codex exec` and verify the result. Codex runs as a
subprocess inside the worker's worktree, spends the Codex subscription's
tokens, and never reads or writes the bus. "Forgets to post" disappears
by construction: the agent that posts is the one whose checklist is
re-injected every firing. This is the v1.13 dispatch philosophy (heavy work
outward, read conclusions) with Codex as the dispatch target.
Mechanics the design depends on (verify against the installed Codex CLI
version before finalizing wording; pin any deviations in the packet):
`codex exec "<prompt>"` — non-interactive, runs to completion, prints the
final message. Run from the worktree root; `--full-auto` (or the
equivalent sandbox flag) so it can edit files and run commands unattended.
`codex exec resume --last "<prompt>"` — continues the most recent Codex
session, preserving its working context across loop firings on a long row
and across verification-failure re-prompts.
Codex reads `AGENTS.md` at the repo/worktree root the way Claude Code reads
`CLAUDE.md` — project conventions go there once, tool-neutral.
2. The changes (summary)
#	Change	Deliverable	Cost to implement
1	Codex-wrapper BOOTSTRAP packet variant	`bus/INBOX/_agent_/0000-00-00T0000Z-ryan-BOOTSTRAP-codex-wrapper.md`	new file (start from the existing BOOTSTRAP)
2	§5 launch card for the wrapper worker	WORKFLOW-TEMPLATE.md §5 + changelog entry	one card + a cadence note
3	One-command bus posting	`bus/tools/bus-post.ps1`	new script
4	Tool-neutral `AGENTS.md` skeleton	`repo/AGENTS.md` + pointer from `repo/CLAUDE.md`	new file + one line
5	Setup-checklist + house-rules mentions	HOW-TO-USE.md, bus/README.md	a few lines each
1–2 are the feature. 3–4 are hygiene that helps every agent (3 mechanizes the
real-UTC-stamp and commit-after-every-post rules; 4 answers the open
PotentialChanges review question — one tool-neutral bootstrap file, both
harnesses route through it). 5 keeps the docs honest.
3. The wrapper cycle in full (what the packet must encode)
Anatomy of one firing, layered on the standard worker cycle — the delta-check
opener, cursor advancement, and bus rules are unchanged and stay in the launch
card; the packet adds only the delegation discipline:
Delta check first, Codex never wakes on an idle cycle. Nothing new and
no row in progress → advance cursors, end. An idle firing costs a few
hundred cheap-model tokens and zero Codex tokens.
Claim, then assemble a task packet. Self-contained: the TASKS row's
requirements and "done" definition, relevant contract excerpts (excerpts —
not doc pointers; Codex doesn't share the wrapper's Read scope), file
paths, acceptance criteria, environment facts. The packet is the entire
interface — Codex gets no bus access and no conversation history beyond
its own resumed session.
Dispatch: `codex exec --full-auto "<task packet>"` from the worktree
root; later firings and follow-ups on the same row use
`codex exec resume --last`.
Verify yourself — the gate does not move. One live verification before
any DONE applies to the wrapper, on Codex's output: test suite, lint,
build, contract-diff-empty, one live exercise of the new surface. Failures
go back via `codex exec resume --last "tests X/Y fail with <output>; fix"`.
Cap the fix loop (3 rounds); past the cap, stop and post a QUESTION or
BLOCKED — don't let two agents grind against each other unattended.
The wrapper does all recording: commits to `agent/<name>` (wrapper is
the committer of record; note "implementation: codex" in the message body
if attribution is wanted), posts READY/DONE/STATUS, commits the bus.
Guardrails to state explicitly in the packet:
Codex never touches the bus, TASKS.md, STATUS, or any INBOX. If Codex's
output asks a question, the wrapper either answers it from its own Read
scope or escalates it as its own QUESTION to `INBOX/ryan/`.
Contract files are excluded from Codex's writable scope. A row that
needs a contract change is CONTRACT-CHANGE serialization first (wrapper's
job, per COORDINATION §5-6), Codex dispatch after.
Model pinned at launch (haiku default; sonnet if verification judgment
needs to be sharper) — no `/model` switches mid-loop (v1.12).
Wrapper context stays lean: read Codex's final message and the
verification output, not its transcript. File-heavy surveys still go to
subagents, not into the loop context.
Honest reporting: the wrapper's DONE states what it verified, never
restates Codex's claims as verification.
4. Edits to apply
4.1 `bus/INBOX/_agent_/0000-00-00T0000Z-ryan-BOOTSTRAP-codex-wrapper.md`
Copy the existing BOOTSTRAP skeleton and add a Delegation section between
"Ownership" and "Read scope" carrying §3 above: the you-don't-implement rule,
task-packet contents, the two `codex exec` command forms, the fix-loop cap,
and the guardrail list. Keep the rest of the skeleton identical — the wrapper
is a normal worker in every other respect. Add one line to the Read-scope
intro: the Read scope is the wrapper's budget; Codex sees only what the
task packet quotes.
4.2 WORKFLOW-TEMPLATE.md §5 launch card
Add after the worker card, marked as a variant. Same shape as the existing
card (delta check opener, bus-status digest, cursor advancement, commit the
bus after every write) with the delegation clause added and the model swapped:
```
cd <worktrees>\<proj>-<agent>
claude --model haiku --add-dir ..\..\<proj>-bus
/loop 10m You are the <agent> agent for <proj>, a CODEX WRAPPER: you own the
bus protocol and verification; codex exec does the implementation. [standard
cycle opener verbatim from the worker card] ... For your claimed row, follow
your BOOTSTRAP's Delegation section: assemble the task packet, run codex exec
(resume --last on continuing rows), verify the result yourself (one live
verification before any DONE), commit to your branch, post and commit the bus.
Codex never touches the bus. The bus is your only channel — never wait for
direct chat input.
```
Cadence note to add: wrapper cycles that dispatch Codex run long — a `codex exec` turn can take many minutes and the firing waits on it. That's fine
(`/loop` queues the next firing); optionally run dynamic pacing per §5.5.
Also add the cost trade in one sentence: a small cheap-model loop overhead
buys implementation labor billed to the Codex subscription.
Log the change in the template changelog (next version number) with a
one-line rationale.
4.3 `bus/tools/bus-post.ps1`
One command that makes a correct post atomic — the ritual it replaces (write
file with naming convention, stamp real UTC, commit the bus) is the part
agents drop. Shape:
```
bus-post.ps1 -Agent <from> -Type <TYPE> -Msg "<body>" [-To <recipient>]
```
`-To` present → writes `INBOX/<recipient>/<UTC-ts>-<from>-<TYPE>.md`;
absent → appends the entry to `BROADCAST.md` under the header rules.
Stamps real UTC itself (`Get-Date` UTC — never trusts the caller).
Commits the bus repo with a one-line message.
Multi-line bodies via `-File <path>` as an alternative to `-Msg`.
Mention it in `bus/README.md` next to `bus-status.ps1` and reference it from
both BOOTSTRAP skeletons ("post via `tools/bus-post.ps1` — it stamps and
commits for you"). Manual posting stays legal; the script is the paved road.
4.4 `repo/AGENTS.md`
Tool-neutral session-start file, resolving the open PotentialChanges review
question (one file routes both harnesses). Contents: the compact
mandatory-read routing that `repo/CLAUDE.md` carries today (this file →
COORDINATION §3–6 → your ARCHITECTURE sections → your packet), the
don't-read-in-full rule, and the house invariants that bind ANY coding agent
in the repo (frozen contract, one live verification, owned paths only).
Slim `repo/CLAUDE.md` to Claude-specific notes plus a first-line pointer:
"Read `AGENTS.md` first — it is the canonical bootstrap for all agents."
Codex picks up `AGENTS.md` natively, so dispatched `codex exec` runs inherit
the invariants even though the task packet is their only briefing.
4.5 HOW-TO-USE.md + bus/README.md mentions
HOW-TO-USE step 5 (bootstrap packets): note the codex-wrapper variant
exists and when to use it (a track whose implementation you want on the
Codex subscription; wrapper model cheap, pinned).
HOW-TO-USE hard-won rules: add one line — Codex (or any loop-less agent)
never talks to the bus directly; it runs as a dispatched subprocess of a
worker that does.
bus/README house rules: same one-liner, plus the bus-post.ps1 mention.
5. Acceptance
[ ] All five deliverables exist; placeholders follow existing `<...>`
conventions; no real project names leak into skeletons.
[ ] The wrapper packet variant diffs from the standard BOOTSTRAP only by
the Delegation section and the Read-scope line (rest stays in sync).
[ ] `bus-post.ps1` dry-run: a BROADCAST post and an INBOX post from a
scratch bus copy each produce one correctly named/formatted file edit
and one bus commit with a real-UTC stamp.
[ ] WORKFLOW-TEMPLATE changelog entry added; version bumped.
[ ] No gate weakened: grep the diff for the invariants (one live
verification, contract freeze, merges at Ryan's direction, commit bus
after every write) — all still stated, none rerouted through Codex.