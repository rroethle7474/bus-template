# Project Workflow Template — mock → architecture → parallel agents

The end-to-end lifecycle for building with parallel Claude agents. Proven on
`HesOnFire` v1 (2026-07-05): contract freeze → shipped-and-accepted in ~90
minutes of parallel build, **zero contract changes post-freeze**, one defect
caught before acceptance. Proven again on `MarketTracker` v1 (2026-07-06):
three tracks, zero contract changes post-freeze, and a mid-build 5-hour
session-limit interruption absorbed cleanly by the §5 interruption protocol —
the resumed session ran acceptance → defect fix → close-out in one pass off a
27-line resume packet. This doc is the umbrella; `HOW-TO-USE.md` covers the
bus mechanics it plugs into (Phase C step 6 onward).

**This file is versioned by retro** — after every build, run the Retro ritual
(§8) and fold the learnings into the Changelog (§9) and the relevant phase.
Never let a lesson stay only in your head or a dead bus.

---

## 0. The flow at a glance

| Phase | Session | Output | Why it exists |
|---|---|---|---|
| **−1. Kickoff brief** | you (~10 min, or any quick chat) | one-page `PROJECT-BRIEF.md` | The single seed both generator sessions share — keeps the mock and the architecture describing the SAME product while diverging on the details |
| **A. Design mock** | Claude Design | hi-fi prototype + handoff README (tokens, interactions, business logic) | The mock is a requirements doc in disguise — it surfaces features you haven't decided on yet |
| **B. Architecture** | one Claude session | `Architecture.md`: goals/non-goals, principles, stack, contract of record, module layout, agent tracks, roadmap, open decisions | Single-purpose files + a frozen contract are what make parallel agents possible |
| **C. Planning + Phase 0** | orchestrator session (the same one that later runs the build) | decisions-in-force, `DEV-NOTES.md` ground truth, frozen contract on `main`, fixtures, stub surfaces, filled bus, worktrees | Converts every assumption into a verified fact BEFORE agents can build on a false one |
| **D. Parallel build** | 1 orchestrator loop + N worker loops | tracks land via verified merge waves | The bus + guardrails keep N agents fast without stepping on each other |
| **E. Close-out** | orchestrator | browser acceptance, docs = shipped reality, worktrees/branches retired, bus archived | A stale CLAUDE.md misleads every future session; an unretired worktree confuses every future build |

**The one-sentence version:** decide everything decidable up front, verify
everything verifiable up front, freeze the contract, then let agents run at
full speed inside those walls.

Session-zero kickoff cards — copy-paste prompts that point a fresh session
at the right reading for Phase B, Phase C, and the brownfield
tier-test/archaeology starts, plus the per-session `--add-dir` access map —
live in `STARTER-PROMPTS.md` (kit root). Phase D launch cards are in §5.

(After v1 ships, changes flow through the §7.5 maintenance tiers — the full
machinery re-erects only when a change's blast radius demands it.)

---

## 1. Phase −1 — Kickoff brief (the seed)

One page, ~10 minutes — write it yourself or talk it out in any quick chat.
This is deliberately **NOT a spec**: the mock (Phase A) and Architecture.md
(Phase B) ARE the spec, hardened; a heavyweight upfront spec duplicates their
work and then drifts out of sync with both. The brief exists so both generator
sessions start from the same seed.

`PROJECT-BRIEF.md` skeleton:

```
# <project> — kickoff brief
Problem / why now:   <2–3 sentences>
User:                <who, and how they'll actually use it>
v1 must-haves:       <bullets — the demo that makes you smile>
Explicitly NOT v1:   <bullets — name them so nothing gets built by accident>
Constraints:         <local vs hosted · stack standards · data sources · cost limits>
Existing system?:    <greenfield | repo path + do-not-touch list (see §7)>
Open questions:      <what you genuinely haven't decided yet>
```

**The authorship-separation rule (why the brief matters):** feed the SAME
brief to Phase A and Phase B in separate sessions and let their outputs
diverge — then the orchestrator, which authored none of it, reconciles them
in §C1. The mock-vs-architecture conflicts ARE the decision list, and they're
only findable if no single session wrote everything. (HesOnFire: the heat
score, custom range, and POS decisions all surfaced exactly this way.)

**Who reads what:**
- **Phase A** (Claude Design): the brief.
- **Phase B** (architecture session): the brief + the mock README + only the
  quality-bar checklist in §3 — not this whole template.
- **Phase C** (orchestrator): everything — brief, mock, Architecture.md, this
  entire template, and the bus-template kit. It reviews artifacts it didn't
  write; that's the point.

## 2. Phase A — Design mock (Claude Design)

Input: the Phase −1 brief. Generate the mock before architecture — it forces
product decisions while they're still cheap.

Demand in the handoff README (Claude Design produces this if asked):
- **Design tokens**: exact hex/px/font values — agents recreate faithfully only
  if the spec is exact.
- **Interactions & behavior**: sort semantics, tiebreaks, filter behavior,
  empty/edge behavior.
- **Business logic**: any formula the mock computes (scores, aggregations) —
  you'll decide later whether it ships.
- **State management sketch**: what's client state vs server data.

> Learning (HesOnFire): the mock WILL contain features that conflict with your
> architecture instincts (composite score, custom ranges, extra columns).
> That's a feature, not a bug — each conflict becomes an explicit up-front
> decision instead of a mid-build improvisation by an agent.

**Audit the README before anyone consumes it (v1.13):** when the mock lands,
dispatch the `mock-readme-auditor` subagent (card in `repo/agents/`) once —
it reads the mock's SOURCE and returns gaps/contradictions vs. the README.
Fold the findings into the README (or log them as explicit open decisions)
BEFORE the architecture session and the C1 reconciliation consume it — the
planning sessions read only the README, and C1 must operate on two clean,
complete artifacts.

## 3. Phase B — Architecture session

Input: the brief + the mock README, in a fresh session (not the one that will
orchestrate). One output: `Architecture.md`. Prompt skeleton:

```
I'm building <project> — <one-paragraph purpose>. Local/single-user? Hosting?
My standards: <backend stack>, <frontend stack>. A Claude Design mock exists
at <path> — review its README. Write an Architecture.md optimized for a
parallel multi-agent build: goals AND explicit non-goals; design principles;
stack table; the full data model + API contract (this becomes the frozen
contract of record — pin exact shapes); module layout where EVERY FILE HAS
ONE JOB (each file = a clean unit of agent work); a build-order section with
2–4 parallel tracks and their dependencies; an extension roadmap where each
future feature lands in an existing seam; an Open Decisions section for
anything you couldn't decide.
```

Quality bar — the doc is agent-ready when:
- [ ] The API contract section could be handed to two teams who never talk.
- [ ] Every module has one job; no file appears in two tracks' ownership.
- [ ] Non-goals are named specifically (nobody builds them by accident).
- [ ] Each roadmap item names the seam it lands in.
- [ ] Open decisions are listed, not silently resolved.

## 4. Phase C — Planning + Phase 0 (the orchestrator session starts here)

Use the session that will LATER run the build — it accumulates all context.
It gets everything: the brief, the mock, Architecture.md, this template, and
the bus-template kit. (If planning runs heavy, Phase D may instead start as a
FRESH orchestrator session bootstrapped from the C6 runbook — continuity
lives in the artifacts, not the session.)

### C1. Reconciliation → decisions-in-force
Have the orchestrator review Architecture.md and the mock **against each
other** and surface every conflict as a decision (the mock's extra features,
the doc's non-goals, staffing, storage, any open decision). Answer them all;
they become the numbered **decisions-in-force** (D1, D2, …) in TASKS.md that
agents must not re-ask. Also decide staffing (HOW-TO-USE step 4 heuristic).
**Reconcile the mock's placeholder DATA COLUMNS against the contract too,
not just its decisions** — a mock invents whatever fields make its demo
look right (HesOnFire v1.4: the mock's pick rows showed a POS field the
frozen Prediction row doesn't serve; caught at build, cheap to catch at
acceptance). And re-derive any spec list the mock's prose implies: silently
DROPPED spec items are as much a conflict as added ones (v1.4: a pinned D59
output column missing from the mock's table needed an owner ruling).

**Do not delegate the reconciliation itself (v1.13).** The conflicts between
the two artifacts ARE the decision list, and they are findable precisely
because the orchestrator reads both raw and unmediated, having authored
neither. A summarizing subagent inserts a third author between — and
summaries resolve small conflicts *silently*, the exact failure the
authorship-separation rule exists to prevent. Both artifacts are working
set anyway (referenced all build long), so there's no token win to be had.
Permitted, optional: after producing your OWN conflict list, a subagent may
independently produce a *candidate* list as a completeness check — additive,
never substitutive; any conflict it found that you missed gets adjudicated
by you against the raw artifacts.

### C2. Ground-truth pulls  ⭐ highest-leverage step
For every external dependency (API, library, scrape target, existing system):
**run it for real, now** — as dispatch-and-review (v1.13): one
`ground-truth-probe` subagent per dependency, **dispatched in parallel**
(which also compresses Phase C wall-clock). Each probe runs the dependency,
saves the raw sample to disk FIRST as the fixture source, and returns pinned
facts — exact column names/dtypes, payload shapes, encodings, edge rows,
auth quirks — each with a verbatim excerpt from the raw output, plus 1–3
proposed smoke assertions and a mandatory anomalies section. The
orchestrator reviews the pinned-facts blocks and writes/approves the
`DEV-NOTES.md` entries; raw payloads never enter the orchestrator context.

Rules that make this work (they now bind the probe cards' output):
- DEV-NOTES states: "facts, not guesses — if reality differs, QUESTION the
  bus, don't improvise; update this file in the same commit as the fix."
- Every "pinned fact" later cited in a bootstrap packet must come from here.
- **Reality will still get you once** (HesOnFire: mojibake names survived TWO
  verifications because the escape text was pure ASCII). So also add smoke
  ASSERTIONS for facts that matter — a pinned fact plus a regression check.

### C3. Contract freeze as a joint review
Orchestrator drafts the contract files (schemas, types twin, interfaces, DDL)
FROM the ground truth; you personally review those few files — they're the
only ones where a mistake is expensive. Live-verify the contract itself
(round-trip test: write → read → equality, including nulls/edge shapes).
Then commit the freeze to `main`. Verification must run the BUILD'S OWN
commands (each track's real build/test invocation, e.g. `tsc -b`, not a
lookalike like `tsc --noEmit`) — a lookalike can false-green a tree the
build itself rejects (HesOnFire wave 3).

### C4. Phase 0 scaffold
- Fixtures generated **from the real ground-truth sample** (edge rows
  included) — agents exercise real shapes from minute one.
- Stub surfaces that serve those fixtures with REAL validation and honest
  errors (a stub that fake-succeeds misleads; a 501 with a clear message
  teaches the error path).
- Consider absorbing tiny foundational implementations into Phase 0 (HesOnFire
  absorbed the ~50-line db layer) — every downstream track then starts against
  working code, and you review it while you're both looking.
- Environment sanity run via the `env-sanity-runner` subagent (v1.13): it
  boots every dev server / toolchain from a clean state following only the
  repo's own docs (that's part of the test) and returns PASS/FAIL + gotchas
  per component, full logs staying on disk — so N agents don't each
  rediscover the same OS quirks and boot logs never enter the planning
  context. The gotchas become DEV-NOTES / bootstrap-packet environment facts.
- **Worktrees are cut LAST**, from the finished Phase-0 main — identical
  verified baseline for every branch.

### C5. Fill the bus (see HOW-TO-USE.md steps 3–5)
TASKS.md gets: decisions-in-force, READY-milestone table, per-track rows with
deps and "done means" criteria, deferred table (name what NOT to build).
BOOTSTRAP packets get: identity/worktree/rows/ownership, the pinned facts
relevant to that agent, and the guardrails:

- **"The bus is your ONLY channel"** — never end a session awaiting chat input.
- **Plan-first on critical-path rows** — post a ≤5-line FYI plan, then proceed
  without waiting; orchestrator redirects within minutes if it's off.
- **Timebox** — blocked >30 min on a library/env issue → BLOCKED post, stop digging.
- **One live verification before any DONE** — and say honestly what wasn't verified.
- **Read scope** (fill it per agent, v1.6) — the packet names the exact
  ARCHITECTURE.md sections and pinned DEV-NOTES facts that agent's rows need,
  plus a do-not-load list. Workers read to the scope, not the whole doc;
  full reads are reserved for reviews / contract work / cross-ownership tasks.

### C6. Write the runbook (last act of Phase C)
Fill `<proj>-bus/RUNBOOK.md` (skeleton ships with the bus): board state,
decision deltas, the pre-staged wave plan, environment facts, ordered resume
steps. ~10 minutes of assembling pointers, not new prose. It is the STANDING
resume packet: the session-limit drill refreshes it rather than authoring one
from scratch, and when the planning session is too heavy to carry into the
build, a fresh Phase-D orchestrator starts from RUNBOOK.md + the BROADCAST
tail — nothing else.

## 5. Phase D — Parallel build

### Launch card (copy-paste per terminal)
Workers, one per worktree, launched DIRECTLY with their loop (first firing
drains the inbox and finds the BOOTSTRAP):

```
cd <worktrees>\<proj>-<agent>
claude --model opus --add-dir ..\..\<proj>-bus
/loop 10m You are the <agent> agent for <proj>. Start each cycle with the
delta check: git -C ../../<proj>-bus log --oneline <last_seen>..HEAD (your
last_seen: SHA is in your STATUS file) + a glob of your own inbox. Nothing
new and no row in progress → advance last_seen and end the cycle WITHOUT
reading any bus file in full. Otherwise run
pwsh ../../<proj>-bus/tools/bus-status.ps1 -Agent <agent> (one digest: pending
inbox, BROADCAST since your cursor, open rows, stale statuses), drain your
inbox (your BOOTSTRAP packet is there — follow it fully on first cycle,
INCLUDING its Read scope), read the new BROADCAST entries as diffs and advance
last_seen_broadcast + last_seen in your STATUS, check TASKS.md. Continue your
in-progress row; if an ANSWER or READY unblocks you, resume immediately.
Commit the bus after every write. The bus is your only channel — never wait
for direct chat input.
```

**Codex-wrapper variant (v1.15)** — same worker, implementation delegated to
a Codex CLI subscription. The reliability of workers comes from the harness,
not the model: `/loop` re-injects the full cycle checklist every firing, so
a cheap Claude session owns the loop, the entire bus protocol, and
verification, and shells out to `codex exec` for the labor. "Forgets to
post" disappears by construction — the agent that posts is the one whose
checklist is re-injected every firing. Codex runs as a subprocess inside
the worker's worktree and never reads or writes the bus (the v1.13
dispatch philosophy with Codex as the dispatch target). Use the
`BOOTSTRAP-codex-wrapper` packet variant (ships next to the standard one):

```
cd <worktrees>\<proj>-<agent>
claude --model haiku --add-dir ..\..\<proj>-bus
/loop 10m You are the <agent> agent for <proj>, a CODEX WRAPPER: you own the
bus protocol and verification; codex exec does the implementation. Start
each cycle with the delta check: git -C ../../<proj>-bus log --oneline
<last_seen>..HEAD (your last_seen: SHA is in your STATUS file) + a glob of
your own inbox. Nothing new and no row in progress → advance last_seen and
end the cycle WITHOUT reading any bus file in full (idle firings cost zero
Codex tokens). Otherwise run pwsh ../../<proj>-bus/tools/bus-status.ps1
-Agent <agent> (one digest), drain your inbox (your BOOTSTRAP packet is
there — follow it fully on first cycle, INCLUDING its Delegation section
and Read scope), read the new BROADCAST entries as diffs and advance
last_seen_broadcast + last_seen in your STATUS, check TASKS.md. For your
claimed row, follow the Delegation section: assemble the self-contained
task packet, dispatch codex exec --full-auto (codex exec resume --last on
continuing rows and fix rounds, 3-round cap), verify the result YOURSELF —
one live verification before any DONE — commit to your branch, post and
commit the bus (tools/bus-post.ps1 stamps and commits for you). Codex never
touches the bus. The bus is your only channel — never wait for direct chat
input.
```

Wrapper cadence & cost: cycles that dispatch Codex run long — a `codex exec`
turn can take many minutes and the firing waits on it. That's fine (`/loop`
queues the next firing); optionally run dynamic pacing per §5.5. The trade
in one sentence: a small cheap-model loop overhead buys implementation
labor billed to the Codex subscription. Pin the wrapper's model at launch
(haiku default; sonnet if verification judgment needs to be sharper) — no
`/model` switches mid-loop.

Orchestrator (the Phase-C session, strongest model — context is already
loaded; `/add-dir ../<proj>-bus` there if not done at C5. Or a FRESH session
opened with `claude --add-dir ../<proj>-bus` and: *"Read
../<proj>-bus/RUNBOOK.md and the BROADCAST tail, then run the loop below"* —
C6 makes that a full bootstrap):

```
/loop 5m You are <you>(orchestrator) for <proj>. Start each cycle with
pwsh ../<proj>-bus/tools/bus-status.ps1 (the whole board in one digest). Drain
../<proj>-bus/INBOX/<you>/, process new BROADCAST entries (advance your cursor),
scan for stale STATUS and TASKS state. Answer QUESTIONs decisively within the
decisions-in-force (ANSWER to the asker's inbox + DECISION to BROADCAST), review
plan-first FYIs on critical-path rows, unblock BLOCKED agents, and direct merge
waves when READY milestones land; refresh RUNBOOK.md at wave boundaries. Log
every call as a DECISION entry; only true scope expansions or cost-profile
increases queue for <you>.
```

Cadence logic: workers 10m (loop is their safety net, not their engine),
orchestrator 5m → worst-case unblock latency ~15 min at half the churn.
Never tighten cadence below the card's default hoping to "help the cache" —
it only multiplies firings. Workers on long heads-down rows may run `/loop`
in dynamic (self-paced) mode and stretch to 20–30 min while the bus is quiet
(§5.5).

**Delegation:** if you'll be away, the orchestrator's FIRST cycle posts a
DECISION recording its authority (make all calls within decisions-in-force,
log everything; only scope expansions / cost-profile increases queue for you).

### Orchestrator merge-wave protocol
Land verified work promptly, small waves, at READY milestones:
1. Merge the **announced, verified SHA** — not the branch tip (unverified
   commits stay on-branch).
2. `contract-diff-empty` check on every wave (diff the contract files).
3. **Verify on the merged tree yourself** — re-run the smoke, boot the stack,
   exercise the new surface. Independent verification catches what the
   author's couldn't.
4. Flip the TASKS row to `done + on main (@sha)`, post DONE with what YOU
   verified.
5. **Tip moved past the announced SHA?** `git patch-id` both commits: identical
   → merge the ANNOUNCED SHA anyway (no content loss; the worker's next rebase
   absorbs the duplicate) and note the drift in the DONE; different → require a
   re-announce. Workers: re-announce whenever you re-rebase after a READY
   (recipe-maker wave 5).
6. **Lost READY post fallback:** if a worker's TASKS row names an exact SHA +
   verification summary but the READY never appeared on BROADCAST (append
   races happen — see gotchas), the row edit is an acceptable
   announcement-of-record: verify tip == named SHA, run the gates, merge, and
   log the ruling in your DONE (recipe-maker wave 4).

### Session-limit & interruption protocol (make ANY stop cheap)

A 5-hour rolling session window WILL close mid-build eventually — one
orchestrator + N workers burn it faster than solo work. MarketTracker hit it
mid-Phase-D and lost nothing, because interruption safety is two standing
invariants plus a 10-minute drill, not an emergency:

**Standing invariants (always true, from the first fan-out):**
- Durable state lives ONLY in branches + the bus. Ledger rows current on
  every transition, STATUS updated on every claim/finish, working trees
  clean at every loop-cycle end. Then any session can die at any moment and
  lose at most one loop-cycle of work.
- **Announced SHAs are frozen** — after a READY posts, no amends. The next
  session merges what was announced without re-verifying authorship.
- **Pre-stage the next wave** as a DECISION the moment its gates are
  imminent (MarketTracker posted the full R4 merge plan before READY-3
  landed) — the resume session executes a written plan instead of
  reconstructing intent.

**The handoff drill (orchestrator calls it when the window nears its limit):**
1. Post a DECISION activating the protocol; directive to every worker inbox:
   finish the in-flight row only if minutes from a verified point, else
   **pause AT a verified point — never rush a READY**.
2. Each worker: confirm working tree clean, write `HANDOFF` to its own INBOX
   (durable state + SHAs, files owned/changed, env facts, gotchas, ORDERED
   resume steps), STATUS → stood down.
3. Orchestrator **refreshes `RUNBOOK.md`** (the standing resume packet from
   C6): board state, pre-staged next actions, gotchas (ports, clock skew),
   open directives. Commit the bus repo as a snapshot.
4. Next session: read RUNBOOK.md → re-read the BROADCAST tail →
   continue. No other archaeology should be needed.

**Pacing rules that avoid the scramble:** stop at phase boundaries when you
can; the atomic unit of a merge wave is one merge + its contract-diff gate
(interrupting BETWEEN merges is safe; mid-merge is not); a merged-but-not-yet-
accepted main is an explicitly safe resume point — say so in the DONE post.
Don't start browser acceptance you can't finish; it defers whole.

### Gotchas ledger (Windows/toolchain — extend every build)
- **Port hygiene:** multiple agents run dev servers on the same default ports
  across worktrees — and unrelated projects squat ports too (MarketTracker's
  acceptance found another app's dev server on 8000). Before trusting any
  curl, verify WHICH server answered: give the app a `GET /api/health` build
  marker and check it (a marker beats faith — HesOnFire caught a stale stub
  only because its 501 message differed). Never kill another project's
  server — use an alt port.
- **Identify processes by CommandLine, never ExecutablePath:** a uv-venv
  `python.exe` is a trampoline, so `Win32_Process.ExecutablePath` reports the
  BASE interpreter (`C:\Python312\...`) — a `-like '*<worktree>\.venv*'`
  match never hits. Match on CommandLine (module + port) + the health marker.
- **Bus stamps drift** across sessions (MarketTracker: one agent ran ~3 min
  fast and two posts raced): trust content + append order, not timestamps,
  when reconstructing the timeline.
- Vite binds IPv6 `::1` — curl `localhost`, not `127.0.0.1`.
- Worktree dirs can't be force-removed while their terminals/processes live —
  deregister with git anytime; delete folders after terminals close.
- PowerShell: `&& $var =` is a parse error (split statements); heavy quoting →
  write a script file instead of fighting escapes.
- npm on Windows can eat `-- --flag` args (HesOnFire: `--port` vanished);
  invoke the tool's binary directly from `node_modules\.bin` when flags matter.
- uvicorn: always `--timeout-graceful-shutdown 3`.
- **Browser-automation element refs go stale** on re-render ticks (a 60s
  clock tick re-creates DOM nodes): a "click succeeded but nothing happened"
  during acceptance is probably YOUR tooling — confirm with a live DOM click
  (`document.querySelector(...).click()`) before filing a defect.
- **A screenshot fired immediately after a tab-switch/nav intermittently times
  out the CDP capture** (renderer busy) — a bare retry succeeds;
  `get_page_text` is a robust fallback for text assertions (unusual-whales E1).
- **PowerShell `-like '*<path>*'` process filters can match the pwsh running
  them** — the command's own CommandLine contains the path string, so a
  `Stop-Process` on the "locker" kills your own session. Filter on `.Path`
  (executable under the dir) and/or exclude `pwsh`/`powershell` (unusual-whales
  E3, hunting a worktree lock).
- **`git worktree remove --force` still fails on a stale `.venv`/`node_modules`
  file handle even after the agent terminal closed** (Windows holds the handle
  a while); git deregisters the worktree from its metadata ANYWAY (`worktree
  list` drops it, `branch -d` succeeds), leaving an orphaned dir for a later
  manual/reboot sweep. Don't block stand-down on the dir delete.
- **STATUS lag ≠ stall.** Agents commit real work while leaving STATUS/BROADCAST
  stale 20–35 min; the git commit log + file mtimes in their worktree are the
  true heartbeat. Check the filesystem before flagging a "dead" terminal
  (unusual-whales: nearly cried wolf on two healthy agents).
- **BROADCAST append races are real — three bites in one build** (recipe-maker):
  posts landing between another session's digest-fetch and its own append made
  entries "invisible", producing wrong "that post doesn't exist" claims and one
  lost-looking READY. Two rules: after appending, re-read the tail to confirm it
  stuck; before ASSERTING an entry is absent, re-read the tail fresh — a
  cycle-start digest is already stale.
- **Host sleep stalls every /loop at once** (recipe-maker: ~90-min gap). On
  resume: all STATUS stale-flags fire together (that's the sleep, not death);
  your own drafted-but-unposted claims are stale — re-digest before acting;
  stamp entries with real `date -u` AT post time, not the time you drafted them.
  Worker sessions may not survive the sleep (Codex track died; Claude tracks
  resumed) — check worktree commits before relaunching anything.
- **Worker-death recovery (HesOnFire wave 3, ~5.5h sleep, one session dead):**
  declare death only on 2+ missed firings AND zero post-wake mtimes/commits/
  posts while siblings resumed. Then: reassign unstarted rows to an idle
  capable worker via DIRECTIVE carrying (a) an **escape clause** — the dead
  worker may reclaim if it resurrects before the new owner posts a claim-FYI
  (the claim post is the mutex) — and (b) a **warm-standby auto-claim**: if
  the owner goes silent 2+ cycles with no commits again, the standby claims
  immediately, no new ruling. Freeze the dead worker's branch until the
  ruling settles; never let two writers touch it. Queue an operator note to
  the human; block nothing on them.
- **Clock SOURCES can disagree on one box** (HesOnFire wave 3: git-bash
  `date -u` served stale time while PowerShell `[DateTime]::UtcNow` was
  correct). Verify your stamp source once per session; append order remains
  authoritative over stamps, as ever.
- **Windows curl.exe needs Windows-style paths in `-F` multipart args** even
  when invoked from Git Bash (`/c/...` → curl error 26); and uvicorn binds
  `127.0.0.1` — probe that, not `localhost` (which can resolve `::1` first),
  the mirror image of the Vite-binds-`::1` gotcha.

## 5.5 Token & cache hygiene

Facts the rules below depend on (v1.12):

- **Prompt caching is automatic and already working.** Claude Code manages
  cache breakpoints itself; recent sessions use up to a 1-hour cache TTL, so
  5m/10m loop cadences re-enter with a warm cache. Cached tokens count at
  roughly a tenth of uncached input.
- **Every loop firing re-sends the session's entire conversation.** A worker
  at ~150k context firing 6×/hour → ~90k token-equivalents/hour of pure
  re-reading *per agent, at full cache-hit rates*, before any real work.
  Multiply by N workers + a 12-firings/hour orchestrator and loop overhead
  rivals the build itself.
- **Cache invalidation is a prefix match.** Anything that changes the request
  prefix forces full-price re-processing of everything after it: switching
  models mid-session, adding/removing MCP servers (tool schemas sit at the
  very front of every request), editing CLAUDE.md mid-build (loaded into the
  prefix), and compaction (rewrites history → next firing re-caches
  everything at the write premium).
- **Auto-compaction is the hidden failure mode of long-lived workers.** A
  session that runs long enough gets compacted *involuntarily*: the harness
  chooses what survives, detail is lost possibly mid-row, and the whole cache
  is invalidated. Strictly worse than a deliberate handoff at a boundary.

Quality in this workflow rests on the *process gates* (frozen contract,
one-live-verification-before-DONE, independent merge-wave verification,
acceptance), which are session-independent — not on any one session's
memory. That's what makes these levers safe: smaller per-firing context,
fewer firings, no invalidation events, and deliberate (never involuntary)
amnesia.

| # | Change | Lever |
|---|--------|-------|
| 1 | Git-delta bus checks — idle cycles near-free | smaller context |
| 2 | Condition-triggered worker recycling via RESPAWN packet | avoid auto-compaction |
| 3 | No cache-invalidators mid-build (model, MCP set, root docs frozen) | no invalidation |
| 4 | Subagents for file-heavy exploration | smaller context |
| 5 | Cadence: never tighter than needed; dynamic pacing when quiet | fewer firings |
| 6 | Rotate BROADCAST.md at phase boundaries | smaller context |

1, 3, 4, 5, 6 are unconditional hygiene — always on. 2 is a **pressure
valve** that fires only on genuinely long builds; on a short build
(HesOnFire-class, ~90 min) its trigger conditions never become true.

### Standing hygiene (changes 1, 3–6)

- **Delta-first cycles** (1): every cycle opens with
  `git -C <bus> log --oneline <last_seen>..HEAD` + a glob of your own inbox;
  nothing new and no row in progress → end the cycle without reading any bus
  file in full; read BROADCAST as diffs, not whole files. Mechanics in
  COORDINATION §5 rule 1; enabled by **commit-the-bus-after-every-write**
  (COORDINATION §5 rule 10).
- **No cache invalidators mid-build** (3): no `/model` switches in a running
  loop session — a different-model subtask goes to a subagent. The MCP
  server set is frozen before launch and trimmed to what the build needs.
  CLAUDE.md / COORDINATION.md / ARCHITECTURE.md are frozen during Phase D —
  doc refreshes are Phase E work, after the loops stop.
- **Subagents for file-heavy exploration** (4): a survey that reads many
  files to answer one question goes to a subagent that returns the
  conclusion; the loop session's own context is re-sent every firing — keep
  it lean.
- **Cadence discipline** (5): see the cadence note under the launch cards —
  never tighter than the card's default; dynamic (self-paced) mode stretching
  to 20–30 min on quiet heads-down rows.
- **BROADCAST rotation** (6): at each phase boundary the orchestrator
  archives the feed to `BROADCAST-phase-<N>.md` and starts the live file
  fresh (header only). Git history + archives remain the full record.

### Worker recycling via RESPAWN (change 2 — the pressure valve)

A worker's accumulated context holds four kinds of knowledge that transfer
very differently to a fresh session: (1) **recorded facts & decisions**
(ANSWERs, DECISIONs, pinned ground truth) — already externalized on the
bus / DEV-NOTES, transfers losslessly; (2) **learned environment quirks** —
codifiable, but only if written down; (3) **tacit design context** —
transfers poorly *unless deliberately distilled*; (4) **in-flight working
state** — transfers worst (pausing mid-task already forces a HANDOFF).
Right after a row lands verified on main, nearly all remaining value is
types 1–2 (already external) — the cheap moment for amnesia. Mid-row the
ratio inverts — never recycle there. And the veteran doesn't live forever
anyway: on a long build it hits auto-compaction, which is worse than
recycling on every axis (involuntary, mid-stride, lossy on the harness's
terms, cache-destroying). **The choice is not veteran-vs-fresh; it's choose
your amnesia point or let the harness choose it.**

The rules:

- **Asymmetric by role.** The **orchestrator is never recycled** — it is
  the designated context accumulator (Phase C runs in the session that
  later runs the build). Only workers recycle. This is also where the
  volume is: one orchestrator vs N workers.
- **Condition-triggered, not scheduled.** A worker recycles only when **all
  three** hold:
  1. **Clean boundary** — current row landed verified on main (or DONE +
     merge-wave complete), nothing in flight, inbox drained.
  2. **Context is heavy** — roughly past half the context window, or the
     session is approaching auto-compaction.
  3. **Meaningful work remains** in its track. One row from done → finish
     and stand down normally instead.
- **The distillation is the quality protection.** Before stopping its loop,
  the retiring worker writes a `RESPAWN` packet into **its own inbox**
  (skeleton ships in the bus template next to BOOTSTRAP) — one deliberate
  turn converting ~150k tokens of transcript into ~2–3k tokens of curated
  notes, written by the only entity that knows what mattered, while it
  still knows. Any environment facts not yet in DEV-NOTES get pushed into
  DEV-NOTES in the same breath (existing same-commit rule).
- **Relaunch reuses existing mechanics.** The standard one-line launch
  card, unchanged; the fresh session's first cycle drains the inbox and
  finds the RESPAWN packet exactly as it would a BOOTSTRAP. Zero new
  protocol surface.
- **Trial before trusting.** First build with this policy: enable it on
  **one** worker (the most self-contained track) and compare its retro
  metrics against the veterans (§8 questions 7–8).

### Upfront-phase dispatch: working set vs. read-once (v1.13)

The "subagents for file-heavy exploration" guardrail generalizes to the
upfront phases, where the planning session runs the most expensive model
and spikes 0 → ~100k tokens within minutes of Phase C. Before that session
(or the Phase B session) reads anything sizable, apply one test:
**"Will I need to re-reason over the raw content later, or only its
conclusions?"**

- **Working set** (re-reasoned over repeatedly) → read it into the main
  session. This is an *investment*, not waste: cached after first read,
  and it's why the orchestrator can answer QUESTIONs decisively hours
  later. Includes: the brief, Architecture.md, the mock **README**,
  decisions-in-force, DEV-NOTES, TASKS, this template.
- **Read-once bulk** (only conclusions needed) → dispatch a subagent; the
  main session receives the distilled result. Includes: raw API payloads
  from ground-truth probes, existing-codebase file contents, the mock's
  *source code*, dependency-install and server-boot logs, golden-master
  capture output. (Otherwise the orchestrator pays full price to ingest
  bulk, then ~0.1× on every subsequent firing forever, for content it will
  never look at again.)

**Model asymmetry:** exploration subagents run a cheaper tier than the
planning session — synthesis, reconciliation, and contract drafting are
where the strong model earns its cost; probe/survey/capture work is
mechanical. The cards ship in `repo/agents/` and are copied to the product
repo's `.claude/agents/` at setup (HOW-TO-USE step 2); the frontmatter
`model:` field pins the tier (`sonnet`, `haiku`, `opus`, or `inherit`):

| Subagent | Model | Why |
|---|---|---|
| ground-truth-probe | `sonnet` | Mechanical but must transcribe facts exactly |
| archaeology-mapper | `sonnet` | Reading + summarizing code structure |
| golden-master-capture | `haiku` or `sonnet` | Run + record; near-zero judgment |
| mock-readme-auditor | `sonnet` | Careful diffing of behavior vs. doc |
| env-sanity-runner | `haiku` | Boot servers, report pass/fail + gotchas |

The savings multiply: bulk tokens leave the expensive session's *persistent*
context AND run on a cheaper model's *disposable* context. Every card ends
with an output contract the parent acts on alone; fidelity risk is fenced by
raw-fixture-to-disk-first, verbatim excerpts per pinned fact, and the
mandatory anomalies-never-empty-and-silent section, with the standing
smoke-assertion rule as backstop (§8 question 9 audits this). The one place
NOT to delegate: **C1 reconciliation stays raw** (see the do-not-delegate
rule in §C1).

## 6. Phase E — Close-out checklist

- [ ] Final acceptance run by the orchestrator through the REAL UI (browser
      click-through: every advertised behavior, including the paths only
      possible post-integration — e.g. the refresh SUCCESS path).
- [ ] **Adversarial failure-mode probes, end-to-end.** For each failure shape
      the CONTRACT defines (not just transport errors), simulate it at the
      seam and drive it through the UI: boot the app with the upstream
      monkeypatched to raise (a wrapper script that patches before importing
      the app touches no frozen files), plus an HTTP-5xx mode, plus the
      empty-first-run state. MarketTracker's only acceptance defect (R5: a
      200-with-failed-sections response silently swallowed by the UI)
      survived 57 green tests because the contract's PRIMARY failure shape
      had only ever been exercised at the API layer — happy path + transport
      errors through the UI is not enough.
- [ ] **Concurrency probe.** Fire N (~40) concurrent requests at a couple of
      endpoints during acceptance. Happy-path AND adversarial probes are usually
      SEQUENTIAL and miss thread-safety bugs — unusual-whales' SQLite
      cross-thread 500 (`check_same_thread`) passed 56/56 pytest + all
      sequential browser checks and only surfaced under concurrent page-load.
      A green single-threaded suite is not enough; add a deterministic
      cross-thread unit test once found.
- [ ] **Verify data-derived glances against a FRESH backfill, not a hand-seeded
      archive.** unusual-whales' D16 glance read an endpoint the backfill's
      dataset list omitted → empty out-of-box; hand-seeding it via refresh
      during acceptance HID the gap. Run the one-shot backfill on a clean
      archive, then confirm every tab/glance lights up.
- [ ] Defects found at acceptance become gating rows (fix → merge → re-verify),
      not notes.
- [ ] Docs = shipped reality: CLAUDE.md Status (what shipped, how to run it,
      where the backlog lives), Architecture deltas, DEV-NOTES corrections.
      Phase-history sections (build order, open decisions) don't need
      rewriting — stamp them "shipped/resolved" with a pointer to the bus;
      cheaper, and the process record stays legible.
- [ ] Stand-down FYI on BROADCAST → workers ACK, stop their own loops, STATUS
      → offline (they do this well when told explicitly).
- [ ] Retire: worktrees removed, `agent/*` branches deleted (`-d` only — it
      refuses unmerged work), orchestrator loop stopped.
- [ ] Bus becomes the immutable historical record (its git log + BROADCAST is
      your build timeline — retro fuel).
- [ ] **Run the retro (§8). Update this file.**

---

## 7. Adapting for EXISTING projects

Same skeleton, different ground truth. The greenfield risk is wrong
assumptions about *external* reality; the brownfield risk is wrong assumptions
about *internal* reality — same medicine: run it, observe it, pin it.

| Phase | Greenfield (above) | Existing-project variant |
|---|---|---|
| A. Mock | full app mock | mock only the new/changed surface; pin "everything else stays visually identical" as a decision |
| B. Architecture | write Architecture.md | **archaeology session**: fan out parallel `archaeology-mapper` subagents (one per subsystem, v1.13) and synthesize their seam maps into the refreshed CLAUDE.md + a FEATURE-ARCH.md for the change — without holding file contents (targeted follow-ups are a narrow re-dispatch, not a broad read); same sections, but "contract of record" = the EXISTING surface plus your deltas |
| C2. Ground truth | probe external APIs | **golden-master captures** via `golden-master-capture` subagent(s) (v1.13): run the current system, save real request/response pairs and current behavior as fixtures; these become regression checks the agents must not break — the orchestrator reviews the capture index, never the raw transcripts |
| C3. Freeze | freeze the new contract | pin the EXISTING contract as the baseline (snapshot the API surface/schemas); deltas to it are the only sanctioned changes; everything else changing = CONTRACT-CHANGE |
| C4. Phase 0 | scaffold + stubs | **seams audit first**: merge the mappers' `## Ownership candidates` outputs into the seam-conflict list (no separate audit pass, v1.13); if two tracks must touch the same file, either refactor-first as a P0 task (create the seam, land it on main before fan-out) or serialize those rows — the call is the orchestrator's, never a subagent's; never let two agents share a file |
| C5. Bus | decisions-in-force | add explicit **"do not refactor / do not touch"** decisions — agents love improving adjacent code; name what's off-limits |
| D. Build | merge waves | every wave's verification includes the golden-master regression run, not just the new feature's checks |
| E. Close | acceptance | acceptance = new behavior works AND old behavior unchanged (golden masters pass) |

Extra staffing note: brownfield tracks are shaped by *seam boundaries*, not
layer boundaries — divide by "who owns which existing modules," and keep one
track for the riskiest shared refactor with everyone else scaffolding ahead
against its frozen interface.

## 7.5 Maintenance mode — change tiers (after v1 ships)

§7 covers *big* changes to existing systems. Most post-ship work is smaller —
bug fixes, tweaks, one-territory features — and re-erecting the full machinery
for those is waste. The key: **the bus and worktrees are scaffolding; the
ARTIFACTS are the permanent infrastructure** (frozen contract, decisions-in-
force, one-job-per-file ownership map, DEV-NOTES pins, drift gates).
Maintenance = matching how much scaffolding you re-erect to the change's
blast radius. Proven the day MarketTracker shipped: its only defect (R5) was
fixed same-day by one session with zero bus/worktree ceremony — safe BECAUSE
the artifacts held (the gates, the module map, and docs-follow-code did the
coordinating that agents otherwise would).

| Tier | Change shape | Machinery |
|---|---|---|
| **0 — direct fix** | bug / small feature inside ONE track's territory; frozen-contract list untouched | One session or one focused agent. Read CLAUDE.md → DECISIONS → the module; state a ≤5-line plan; change; run the drift gates; ONE live verification; update any doc the change contradicts in the same commit |
| **1 — plan first** | scope uncertain | A minutes-long planning pass answering ONE question: does it touch the frozen list or cross ownership boundaries? No → collapse to tier 0 (optionally hand to the territory's agent). Yes → tier 2 |
| **2 — full §7 workflow** | contract deltas, multi-track feature, ≥2 agents in flight | Golden masters, contract-delta freeze, bus, worktrees, orchestrator loop |

**The escalation test is mechanical** — you already maintain the artifact
that encodes it: *does this change a file on the frozen-contract list, or
need two owners in the same file?*

Every tier keeps: plan-first (even solo), the drift gates, one live
verification before done, docs-follow-code in the same commit. Only tier 2
re-erects: **worktrees** (they exist for CONCURRENT mutation — one specialist
on the main checkout needs none) and the **orchestrator loop** (orchestration
serializes contract changes and arbitrates between concurrent workers; with
one worker there's nothing to arbitrate — its maintenance-mode value is
independent verification, which is how MarketTracker's R4 click-through
caught what 57 green tests missed).

**Persistent focused agents — the packet → agent-definition path.** BOOTSTRAP
packets are proto-agent-definitions: identity, owned paths, guardrails,
pinned-fact pointers. Promote a track's packet into a durable
`.claude/agents/<track>.md` the FIRST time a maintenance task lands in its
territory — grow the stable lazily, never build all tracks speculatively:

```
---
name: <proj>-ui
description: Owns frontend/src/** for <proj>. Use for changes inside that territory.
---
You are the ui maintenance agent for <proj>.
Bootstrap: read CLAUDE.md, DECISIONS.md, ARCHITECTURE §7 (your ownership), DEV-NOTES.
Guardrails (invariant): plan-first (≤5 lines, before any code); one live
verification before done; frozen-contract files are READ-ONLY for you —
propose a CONTRACT-CHANGE instead of editing; 30-min timebox then surface;
update the doc a change contradicts in the same commit.
```

The bright line for making agents self-sufficient: **craft in the agent,
truth in the repo.** Agent memory and skills hold how-I-work knowledge (env
quirks, verification recipes, tool patterns); project facts stay in
versioned, reviewed files. An agent that learns a project fact pins it into
DEV-NOTES in the same commit — never hoards it in private memory, where two
agents' memories can silently disagree and no commit review catches the
drift. And procedures want to be SKILLS or committed scripts, not memories:
MarketTracker's outage-simulation harness was rebuilt from scratch twice in
one day — the second time you write a harness, commit it (`scripts/` + a
project verify skill wrapping it).

## 8. Iterating on this template — the retro ritual

After every build (~15 min, while the bus is fresh):

1. In the orchestrator session:
   ```
   Retro time. Read ../<proj>-bus/ (BROADCAST timeline, TASKS ledger, git log)
   and answer: (1) wall-clock freeze→accepted; (2) # contract changes
   post-freeze (target: 0); (3) every stall >15 min and its cause; (4) every
   defect and WHICH stage caught it (packet gap? missing ground truth? missing
   smoke assertion?); (5) every QUESTION and its answer latency; (6) which
   guardrail fired and which was dead weight; (7) did any respawned worker
   re-ask an answered question, violate an established convention, or
   re-derive a recorded fact? (each instance = a gap in the RESPAWN skeleton
   — fix the skeleton); (8) which sessions hit auto-compaction, and could a
   deliberate recycle at an earlier boundary have preempted it? (9) did any
   defect trace back to a fact a subagent summarized away? (if yes, tighten
   that card's output contract). Then propose concrete edits to
   bus-template/WORKFLOW-TEMPLATE.md and HOW-TO-USE.md.
   ```
2. Apply the edits: new gotchas → §5 ledger; new guardrails → §C5 and the
   BOOTSTRAP skeleton; process changes → the phase that owns them.
3. Append a Changelog entry (§9) — date, project, what changed and why.
4. Commit (this folder is a git repo — the template's own history IS the
   record of your process improving).

The metrics in step 1 tell you WHERE to invest next time: contract changes
post-freeze > 0 → Phase C3 was rushed; defects found at acceptance → a smoke
assertion or ground-truth pull was missing; long QUESTION latency → tighten
the orchestrator loop or delegate more; agent idle-stalls → packet/loop
wording needs the never-idle rule reinforced.

## 9. Changelog

- **v1.15 — 2026-07-20, Codex-wrapper worker (CODEX-WRAPPER-BRIEF.md).**
  Lets a Codex CLI subscription do implementation work as a bus worker
  without weakening any gate. Codex driven directly fails this workflow
  structurally: no `/loop` (no timer, no re-injected checklist) and bus
  discipline living in decaying conversation memory — it forgets to post.
  The fix is a harness, not a prompt: a cheap Claude worker session (haiku
  default, pinned) owns the loop, the entire bus protocol, and
  verification, and shells out to `codex exec --full-auto` (continuing
  rows/fix rounds via `codex exec resume --last`) inside its own worktree —
  the v1.13 dispatch philosophy with Codex as the target. Deliverables:
  `BOOTSTRAP-codex-wrapper` packet variant (standard skeleton + a
  Delegation section: self-contained task packets with contract EXCERPTS
  not pointers, 3-round fix-loop cap then QUESTION/BLOCKED, wrapper does
  all recording as committer of record); §5 wrapper launch card + cadence
  note (Codex turns run long — `/loop` queues the next firing);
  `bus/tools/bus-post.ps1` (one-command post: stamps real UTC itself,
  routes INBOX vs BROADCAST with a must-be-seen guard, commits the bus —
  mechanizes the v1.12 commit-after-every-write rule; manual posting stays
  legal); tool-neutral `repo/AGENTS.md` as the canonical all-harness
  bootstrap (read order, house invariants, frozen-contract list — Codex
  reads it natively, CLAUDE.md slimmed to a pointer + Claude-specific
  notes, resolving the open PotentialChanges question). Gates unmoved:
  one-live-verification runs ON Codex's output by the wrapper; contract
  files are excluded from Codex's writable scope; Codex never touches the
  bus.

- **v1.14 — 2026-07-20, session-zero starter prompts + launch-card access
  flags.** New `STARTER-PROMPTS.md` in the kit root: copy-paste kickoff
  cards for the sessions BEFORE Phase D — greenfield Phase B (architecture;
  §3-quality-bar-only read) and Phase C (orchestrator kickoff: reads
  everything, runs C1–C6, pauses for owner ratification at the C3 freeze),
  plus the brownfield kickoff/tier-test card (does the whole job at tier 0
  or says "escalate") and the tier-2 archaeology card. Rationale: a fresh
  empty repo has no CLAUDE.md pointing anywhere — the opening prompt must
  carry the pointers, and ONLY pointers; the artifacts carry the context.
  Also: launch cards now grant bus access at launch (worker card gains
  `--add-dir ..\..\<proj>-bus`; orchestrator card notes `/add-dir` /
  `--add-dir`) — the bus lives outside every working directory by design,
  and a file-tool permission prompt mid-cycle is exactly the
  "waiting on input" the worker guardrails forbid: an unattended worker
  stalls on the dialog. Per-session access map in STARTER-PROMPTS.md;
  nobody adds `worktrees/` (each worker's cwd IS its worktree; orchestrator
  heartbeat checks go through git/PowerShell, not file tools).

- **v1.13 — 2026-07-20, upfront-phase subagents pass
  (UPFONT-SUBAGENTS-BRIEF.md; companion to v1.12's Phase D loop hygiene).**
  Problem: the planning session runs the most expensive model and spikes
  0 → ~100k tokens within minutes of Phase C — mostly bulk read once to
  extract a conclusion, then re-sent (cached, but not free) on every loop
  firing for the rest of the build. Core rule (new §5.5 subsection), applied
  before reading anything sizable: **"will I re-reason over the raw content
  later, or only its conclusions?"** Working set (brief, Architecture.md,
  mock README, decisions-in-force, DEV-NOTES, TASKS, this template) → read
  it in; that's the accumulator investment. Read-once bulk (raw probe
  payloads, existing-codebase contents, mock source, install/boot logs,
  capture output) → dispatch a subagent that returns the distilled result.
  Five agent cards ship in `repo/agents/` (copied to `.claude/agents/` at
  setup step 2), pinned to cheaper model tiers: ground-truth-probe,
  archaeology-mapper, golden-master-capture, mock-readme-auditor,
  env-sanity-runner — each ending in an output contract the parent acts on
  alone. C2 becomes dispatch-and-review (parallel probes; orchestrator
  reviews pinned-facts blocks into DEV-NOTES; raw payloads never enter its
  context); Phase A gains the mock-README audit at the A→B boundary; §7
  archaeology/goldens fan out likewise and the C4 seams audit merges the
  mappers' Ownership-candidates outputs. Fidelity risk is fenced three ways
  — raw-fixture-to-disk-first, verbatim excerpt per pinned fact, mandatory
  anomalies-never-empty-and-silent section — with the standing
  smoke-assertion rule as backstop; §8 gains retro question 9. **C1
  reconciliation stays raw in the orchestrator's own context, deliberately**
  (a summarizing subagent is a third author; summaries resolve small
  conflicts silently — an additive candidate-conflict check is the only
  sanctioned subagent role there). Contract freeze, merge-wave protocol,
  verification gates: untouched.

- **v1.12 — 2026-07-20, token & cache efficiency pass
  (TOKEN-EFFICIENCY-BRIEF.md).** Motivation: every `/loop` firing re-sends
  the session's entire conversation (~90k token-equivalents/hour of pure
  re-reading per ~150k-context worker, before any work), cache invalidation
  is a prefix match (model switches, MCP-set changes, root-doc edits,
  compaction), and auto-compaction is involuntary lossy amnesia that also
  destroys the cache. Six changes, none touching a quality gate (new §5.5):
  (1) **git-delta bus checks** — cycles open with
  `git log <last_seen>..HEAD` + an inbox glob; idle cycles end without
  reading any bus file in full; BROADCAST read as diffs; new STATUS
  `last_seen:` field; enabled by the new **commit-the-bus-after-every-write**
  rule (COORDINATION §5 rule 10). (2) **Condition-triggered worker recycling
  via RESPAWN packets** (new message type + inbox template) — deliberate
  distillation at a clean boundary instead of involuntary auto-compaction;
  orchestrator never recycles; all-three trigger conditions (clean boundary,
  heavy context, work remaining); trial on ONE worker first; §8 retro gains
  questions 7–8. (3) **No cache invalidators mid-build** — model, MCP set,
  and root docs (CLAUDE.md / COORDINATION.md / ARCHITECTURE.md) frozen
  during Phase D; doc refreshes are Phase E. (4) **Subagents for file-heavy
  surveys** — the loop context is re-sent every firing; keep it lean.
  (5) **Cadence discipline** — never tighter than the card default; dynamic
  pacing (20–30 min) on quiet heads-down rows. (6) **BROADCAST rotation** at
  phase boundaries to `BROADCAST-phase-<N>.md`. Explicitly deferred:
  orchestrator/upfront-session context refinement (the next optimization
  target). Verification gates, merge-wave protocol, and contract-freeze
  discipline: byte-identical.

- **v1.11 — 2026-07-17, from the HesOnFire v1.7 (O/U column) SOLO build —
  smallest tier yet: pre-authored spec addendum (written mid-break, §15 in
  the module's own FEATURE-ARCH) → same-session ratify → ship.** **9th
  consecutive 0-contract-changes-post-freeze; 5th consecutive
  0-defects-at-acceptance.** Wall: ~25 min kickoff→accepted (solo, no mock
  round — an additive column reusing a shipped table's patterns wholesale;
  the ONE contract change was declared IN the spec, landed first as its own
  commit). Two lessons pinned: (1) **Schedule the build ON the
  data-availability day the spec's verification caveat points at.** Building
  the morning the upstream went live collapsed C2 ground truth, build, and
  acceptance into one session — and the FIRST live probe, run before any
  code existed, falsified a spec assumption: the proposed `{away,home}`
  day-key is not unique (a real doubleheader sat on the verification
  slate); ruled into the join decision as nearest-start disambiguation
  instead of being discovered as a shipped mis-join weeks later. Probe
  upstream reality before writing the provider, even when the spec reads
  complete. (2) Write degrade-path acceptance gates as **monkeypatch-to-
  RAISE, not return-empty** — the raise wording forced a belt-and-suspenders
  guard at the service call site that the provider's own never-raise
  contract couldn't guarantee; a return-empty gate would have passed
  without it.

- **v1.10 — 2026-07-13, from the HesOnFire wave-4 (matchups v1.5) build.**
  **8th consecutive 0-contract-changes-post-freeze; 4th consecutive
  0-defects-at-acceptance.** 2 tracks + orch, owner reachable (no full
  delegation). ~1h20m worker-parallel build (launch 23:06Z → accepted
  00:27Z — fastest wave) inside ~2h40m freeze→accepted; QUESTION latency
  6–12 min. Proven/learned:
  (1) **The designed tuning escape hatch fired and WORKED.** A
  literature-anchored coefficient table shipped with a build-time
  yardstick (league-mean prediction within ±30% of a gap observed in our
  own data) + "miss → QUESTION with a sweep, never silently retune". It
  missed 3.4× on the first live run; ruled same-hour on worker evidence
  (relative structure kept, absolute scale ×3.0). Any spec shipping
  literature-derived constants should pin this pattern.
  (2) **Empirical threshold-setting at merge time.** Badge-style
  thresholds must not ship as blind defaults or sibling-feature analogies
  (matchup swings ran ~3× weather swings; the analogy default would have
  badged 42% of the board). Ruling declares candidate set + rarity target
  → measure the real distribution on the MERGED tree (scratch refresh) →
  pick → log the numbers.
  (3) **Goldens follow the contract.** A CONTRACT-CHANGE that grows a
  response model must regenerate EVERY golden mirroring that model in the
  SAME commit, and freeze verification must run ALL standing smokes in
  scripts/ — not just the build's own commands (extends the v1.8 lesson;
  the stale prior-wave golden broke that wave's smoke on frozen main,
  caught only because the worker ran smokes beyond its row's bar —
  encourage exactly that).
  (4) **Persisted-badge trap.** benef-style fields are stamped at REFRESH
  time; a scratch board refreshed under a superseded default is NOT
  ship-state — re-refresh after any default amend before visual
  acceptance.
  (5) **Crossing posts** (two rulings vs two worker posts mid-air)
  resolve cleanly with explicit "SUPERSEDES <stamp>" naming + append-order
  authority; never rely on stamps (clock skew chronic).
  (6) Loop hygiene: one worker went quiet 45+ min after its final READY
  despite a stand-by directive; retirement proceeded on DIRECT
  verification (announced SHA an ancestor of main + clean tree + no
  processes) — treat post-READY silence as benign only after that
  three-point check. Also reproduced two ledger gotchas verbatim: the
  self-match when killing by CommandLine from pwsh (exclude pwsh), and
  the invisible-handle node_modules lock (2nd occurrence — worktree dir
  deletion defers to a reboot sweep; branch delete + git deregistration
  are never blocked by it).

- **v1.9 — 2026-07-12, from the HesOnFire v1.4 (simulator) SOLO build —
  first full run of the §7.5 solo tier with mock ceremony retained.**
  Shape proven: FEATURE-ARCH → Claude Design mock → owner ratification of
  mock-embedded decisions as ONE decision number (weather-D51 pattern) →
  single-session build → the full §12/§E gate set run solo. **7th
  consecutive 0-contract-changes; 0 defects at acceptance.** Wall: mock
  accepted → shipped same day (~2h active across a session-limit reset —
  continuity held with zero bus/handoff ceremony because state lived in
  main + the committed spec; the resumed session needed only file re-reads).
  Mock-acceptance findings that motivated the C1 addition above: (1) the
  mock's placeholder board carried a POS column the frozen contract doesn't
  serve — reconcile mock DATA COLUMNS vs types.ts at acceptance, not at
  build; (2) the mock silently dropped a pinned spec output (p90 drawdown)
  — dropped items are conflicts too; owner ruled restore-at-build, logged
  as a rider on the ratification decision. Also proven: acceptance's
  adversarial no-board probe works purely client-side via a
  fetch-reject-then-remount (patch `window.fetch`, bounce the SPA view to
  force the hook's refetch) — no server teardown needed on a shared dev
  box; and a full-page reload mid-acceptance doubles as the
  seed-reproducibility check for deterministic-engine features.

- **v1.8 — 2026-07-12, from the HesOnFire wave-3 (weather module) build.**
  **6th consecutive 0-contract-changes-post-freeze; 2nd consecutive
  0-defects-at-acceptance.** 3 tracks + orch under FULL delegation (owner
  out of the loop end-to-end: 1 QUESTION answered in ~8 min, one Ryan-pinned
  number amended on worker evidence per the D29 precedent, notification
  queued non-blocking). ~2h05m ACTIVE freeze→accepted across a ~7.5h wall
  that absorbed a ~5.5h HOST SLEEP mid-build. Two new protocol pieces
  proven in anger: (1) **worker-death recovery** — a worker session died in
  the host sleep (2nd confirmed occurrence of the recipe-maker failure
  mode); recovery = reassign its unstarted rows to an idle capable worker
  via DIRECTIVE **with an escape clause** (dead worker may reclaim if it
  resurrects BEFORE the new owner posts a claim) + a **warm-standby
  auto-claim trigger** (if the restored owner goes silent 2+ cycles with no
  commits, the standby claims immediately, no ruling needed — a repeat
  failure self-heals). The full cycle ran: death → reassign → resurrection
  → escape-clause reversal → clean finish; zero work lost, zero
  double-writers (claim-FYI ordering is the mutex). (2) **Wave
  resequencing at zero coupling** — a READY verified pre-sleep was merged
  ahead of its planned position (I3 split into I3a/I3b) because it shared
  no files/deps with the pending wave; logged as a DECISION with an honest
  statement of what the early merge did NOT re-verify. New C3 rule from the
  build's one escaped (pre-freeze-era) breakage: **freeze verification must
  run the BUILD'S OWN commands** — `tsc --noEmit` false-greened a tree
  where the build's `tsc -b` failed (a wave-2 dev fixture predated the new
  frozen fields). Gotchas: **two clock SOURCES on one box disagreed**
  (git-bash `date -u` served stale time while PowerShell UTC was correct) —
  verify your stamp source once per session; append order stays
  authoritative. Guardrails that fired: re-read-the-tail saved a worker
  from acting on a superseded directive mid-reassignment; announced-SHA
  rule handled tip drift at every wave; plan-first FYIs caught a
  model-semantics improvement (slate-relative → absolute anchor) BEFORE it
  shipped wrong.

- **v1.7 — 2026-07-09, from the recipe-maker build.** 5th consecutive build
  with **0 contract changes post-freeze**; first with **0 gating defects at
  acceptance** (E3 full matrix clean; one non-gating UX note). 4 tracks
  (3 Claude + 1 Codex), 6 merge waves, gates empty ×6; ~3h wall freeze→
  accepted, ≈1.5h active (a ~90-min HOST-SLEEP gap stalled every loop
  simultaneously — new gotcha + resume rules in the §5 ledger). Zero worker
  QUESTIONs (decisions-in-force held); the build's one latent P0 defect
  (sync `get_db` unusable from async routes) was caught by the OWNING worker
  during implementation, worked around in-territory, escalated as a directed
  FYI, and centrally fixed on orchestrator direction — the ownership +
  touch-note pipeline working as designed. v1.6's context-efficiency kit
  (Read scope, cursor, bus-status.ps1, RUNBOOK) ran its first full build:
  worker plan-FYIs stayed spec-exact off scoped reads; two compressed plan
  FYIs elided binding constraints that orchestrator review caught from the
  full doc — plan-review IS where scoped reading gets its safety net; keep
  it. New protocol rules: merge-wave **patch-id check** for tips that moved
  past their announced SHA (§5.5) and the **lost-READY TASKS-row fallback**
  (§5.6), both exercised in anger. BROADCAST append races bit 3× → the
  re-read-tail rules (§5 ledger). Also proven: key-file-outside-repos spend
  mechanics (B3: 3/3 live calls first-try, ~$0.17, key never echoed, no
  worker ever held it in shell env) and the E3 probe set from v1.2/v1.4
  (adversarial UI probes via fetch-intercept + real keyless/bogus-model
  boots; 40-way concurrency again clean — the v1.4 `check_same_thread`
  lesson pre-empted this build's variant at design time).

- **v1.6 — 2026-07-08, context-efficiency pass (PotentialChanges.md review,
  measured against the unusual-whales build).** Baseline that motivated it:
  a 65KB ARCHITECTURE.md × the "read both docs in full" mandate ≈ ~19k tokens
  of fixed cost per session start per agent (≈200–300k across a build's
  restarts), and a 42KB BROADCAST.md with no read cursor. Changes:
  (1) **repo CLAUDE.md routes targeted reads** — packet Read scope →
  COORDINATION §3–6 → only the named ARCHITECTURE sections; full reads
  reserved for reviews, contract-touching, or cross-ownership work (proof
  point: unusual-whales' post-build CONTRACT-CHANGE shipped off §5.2–5.4
  alone, zero drift). (2) **BOOTSTRAP packets carry a Read scope** (required
  + do-not-load) — the orchestrator tailors each worker's context budget at
  C5. (3) **STATUS gains `last_seen_broadcast`** — agents read BROADCAST from
  the cursor and advance it each cycle; full re-reads only on uncertain
  resume. (4) **`bus/tools/bus-status.ps1`** — one-shot board digest (pending
  inboxes, broadcast-since-cursor, open TASKS rows, stale statuses, runbook
  pointer) replacing the per-cycle multi-file re-read with deterministic,
  token-free output; launch cards now open every cycle with it.
  (5) **C6 + RUNBOOK.md**: Phase C ends by writing the runbook (skeleton
  ships in bus/) — the STANDING resume packet; the session-limit drill
  refreshes it instead of authoring one, and Phase D may start as a fresh
  session from it when planning ran heavy. Deferred (PotentialChanges #4):
  splitting this file into active/GOTCHAS/RETROS — orchestrator-only,
  once-per-build cost; revisit when it outgrows one read.

- **v1.5 — 2026-07-08, from the HesOnFire wave-2 (predictions module) build.**
  4th consecutive build with **0 contract changes post-freeze**. 2 workers +
  orchestrator, ~2h20m freeze→wave-2-merged, ~2h40m to owner acceptance;
  acceptance findings (D26–D30) landed same-session as four gating rows, two
  more merge waves, all gates empty. **Defect-stage audit:** the only code
  defect that reached main (§5 schedule-swallow → silent snapshot wipe) was
  caught by the WORKER's proactive pre-acceptance self-review — add
  "fail-loud vs degrade: classify every upstream call" to the smoke checklist;
  the board-pollution defect traced to an UNPINNED NUMBER ("min-PA" in prose,
  worker picked 20, standard was 50) — **new rule: any threshold named in a
  spec/row carries its literal value**; the evening-refresh leakage class
  (windows derived from UTC-"today" ingest same-day finals) surfaced only at
  owner acceptance — **new rule: any date-window derived from "today" gets a
  UTC-vs-local + partial-day review at design time**. **Process lessons:**
  (1) questions embedded in FYI tails go unseen — a decision-needing question
  is ALWAYS its own INBOX file to the decider (one sat "unanswered" a cycle);
  (2) destructive verification probes (kill server, empty a DB) are announced
  on the bus BEFORE running — two operators probing one port produced a
  benign-but-costly ghost hunt; (3) wave-opener verifies packet delivery
  (`ls` every inbox) before posting the open — a lost BOOTSTRAP packet raced
  a duplicate; (4) **statistical targets need a null model**: an orchestrator
  calibration target set from RAW empirical spread was unreachable without
  abandoning mandatory shrinkage (raw spread = talent + sampling noise) — the
  worker's sweep-backed QUESTION beat the pinned target, and the amendment
  (compare vs regression-adjusted actuals) is the durable form; (5) empirical
  yardsticks turn "tune by eye" into merge gates (actual-vs-model per-game
  distribution as the K-tuning harness). Gotchas: relative sqlite path +
  wrong-cwd boot = decoy empty DB (pin absolute or always boot from the
  canonical dir); STATUS lag ≠ stall reconfirmed — worker loops STOPPING
  (operator-side) is the real stall mode, git commits remain the heartbeat.

- **v1.4 — 2026-07-07, from the unusual-whales build.** 3rd build with **0
  contract changes post-freeze** — freeze-first is now proven, not hopeful. 8
  parallel tracks, 9 merge waves (contract gate EMPTY after each), full build +
  90-day backfill + acceptance in **196/30,000 requests**. Two process
  additions to Phase E: a **concurrency probe** (fire ~40 concurrent GETs) and
  **verify data-derived glances against a FRESH backfill** — the build's only
  *systemic* defect (a SQLite `check_same_thread` cross-thread 500) passed 56/56
  pytest + all sequential browser checks and surfaced ONLY under concurrent
  page-load; and a D16 glance read an endpoint the backfill's dataset list
  omitted (hand-seeding via refresh at acceptance hid it). Gotchas ledger:
  screenshot-after-tab-switch CDP timeout (retry / `get_page_text`), the
  PowerShell `-like '*<path>*'` self-match footgun (a locker hunt killed its own
  pwsh), `git worktree remove --force` failing on a stale `.venv` handle while
  git deregisters anyway (orphaned dir → manual sweep), and **STATUS lag ≠
  stall** (git commits are the true heartbeat — nearly flagged two healthy
  agents dead). Process win confirmed: **full spend-delegation** (bounded by
  archive-first + ≤1 req/s + runaway backstop + a DECISION per authorization)
  removed the human bottleneck with zero incidents. Agents woke at close-out to
  fix their OWN acceptance findings with tests — the ownership map held.

- **v1.3 — 2026-07-06, MarketTracker post-ship discussion.** Added §7.5
  **maintenance mode**: a three-tier model (direct fix / plan-first / full
  §7) keyed to a mechanical escalation test — *does the change touch the
  frozen-contract list or need two owners in one file?* Core framing: bus +
  worktrees are scaffolding, the artifacts (contract, decisions, ownership
  map, pins, gates) are the permanent infrastructure; worktrees and the
  orchestrator loop return only at tier 2 (worktrees = concurrent mutation;
  orchestration = arbitration + independent verification). Added the
  BOOTSTRAP-packet → durable `.claude/agents/` definition path (grow the
  stable lazily) and the self-sufficiency bright line: **craft in the agent,
  truth in the repo** — project facts pin into DEV-NOTES in-commit, never
  into private agent memory; procedures become skills/committed scripts
  (MarketTracker's outage harness was rebuilt twice in one day — commit a
  harness the second time you write it). Evidence: the R5 fix ran as a
  tier-0 change same-day with zero ceremony, safely, because the artifacts
  held.

- **v1.2 — 2026-07-06, from the MarketTracker build.** Added the §5
  **session-limit & interruption protocol** (standing invariants + handoff
  drill + pacing rules) — a 5h window closed mid-Phase-D and the improvised
  version worked so well it's now standing procedure: workers HANDOFF to
  their inboxes, orchestrator writes a resume packet, bus committed as
  snapshot; the resumed session closed everything (acceptance → R5 fix → F1)
  in one pass. Added **adversarial failure-mode probes** to Phase E — the
  build's only defect (R5) escaped 57 green tests because the contract's
  primary failure shape was never driven through the UI. Gotchas ledger:
  uv-venv trampoline (identify processes by CommandLine + health marker,
  never ExecutablePath — the old tip was wrong), port squatting by unrelated
  projects, bus stamp drift (trust content order), Vite `::1`, stale
  browser-automation element refs. Docs close-out: stamp phase-history
  sections "shipped" instead of rewriting. Metrics: 0 contract changes
  post-freeze (2nd build running); 3 merge waves, contract gate empty after
  each; 1 defect, caught AT acceptance by design ("defects become gating
  rows"); READY→resume-packet handoff cost ≈ 10 min, resume cost ≈ one read.

- **v1.1 — 2026-07-05.** Added Phase −1 (kickoff brief): a one-page seed fed
  identically to both generator sessions, with the **authorship-separation
  rule** — mock and architecture are authored in separate sessions from the
  same brief, and the orchestrator (which wrote neither) reconciles them, so
  their conflicts become the decision list. Added who-reads-what routing per
  session. Sections renumbered.

- **v1.0 — 2026-07-05, from the HesOnFire build.** Initial template. Key
  learnings baked in: ground-truth pulls before contract freeze (caught
  Tm-is-a-city-name); pinned facts + smoke assertions (mojibake survived two
  verifications — facts need regression checks, not just documentation);
  plan-first FYI + never-idle + 30-min timebox guardrails; workers launched
  directly with their /loop; worktrees cut last; merge the announced SHA, not
  the tip; independent verification on every merged tree; port hygiene
  (verify WHICH server answered); Fable orchestrator + Opus 4.8 workers split;
  agents self-stand-down cleanly via BROADCAST; bus archived as historical
  record. Metrics: freeze→accepted ~90 min, 0 contract changes post-freeze,
  5 merge waves, 1 defect (caught pre-acceptance by cross-track verification).
