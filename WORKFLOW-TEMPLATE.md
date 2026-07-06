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
the bus-template kit.

### C1. Reconciliation → decisions-in-force
Have the orchestrator review Architecture.md and the mock **against each
other** and surface every conflict as a decision (the mock's extra features,
the doc's non-goals, staffing, storage, any open decision). Answer them all;
they become the numbered **decisions-in-force** (D1, D2, …) in TASKS.md that
agents must not re-ask. Also decide staffing (HOW-TO-USE step 4 heuristic).

### C2. Ground-truth pulls  ⭐ highest-leverage step
For every external dependency (API, library, scrape target, existing system):
**run it for real, now**, and pin the observed facts in `DEV-NOTES.md`:
exact column names/dtypes, payload shapes, encodings, edge rows, auth quirks.
Save a real sample as the fixture source.

Rules that make this work:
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
Then commit the freeze to `main`.

### C4. Phase 0 scaffold
- Fixtures generated **from the real ground-truth sample** (edge rows
  included) — agents exercise real shapes from minute one.
- Stub surfaces that serve those fixtures with REAL validation and honest
  errors (a stub that fake-succeeds misleads; a 501 with a clear message
  teaches the error path).
- Consider absorbing tiny foundational implementations into Phase 0 (HesOnFire
  absorbed the ~50-line db layer) — every downstream track then starts against
  working code, and you review it while you're both looking.
- Environment sanity run (both dev servers boot) so N agents don't each
  rediscover the same OS quirks.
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

## 5. Phase D — Parallel build

### Launch card (copy-paste per terminal)
Workers, one per worktree, launched DIRECTLY with their loop (first firing
drains the inbox and finds the BOOTSTRAP):

```
cd <worktrees>\<proj>-<agent>
claude --model opus
/loop 10m You are the <agent> agent for <proj>. Drain ../../<proj>-bus/INBOX/<agent>/
(your BOOTSTRAP packet is there — follow it fully on first cycle), read new
BROADCAST.md entries, check TASKS.md. Continue your in-progress row; if an ANSWER
or READY unblocks you, resume immediately. The bus is your only channel — never
wait for direct chat input. If nothing is new and your rows are done or your
question is posted, update STATUS and end the cycle.
```

Orchestrator (the Phase-C session, strongest model — context is already loaded):

```
/loop 5m You are <you>(orchestrator) for <proj>. Drain ../<proj>-bus/INBOX/<you>/,
read new BROADCAST.md entries, scan STATUS/ for staleness and TASKS.md for state.
Answer QUESTIONs decisively within the decisions-in-force (ANSWER to the asker's
inbox + DECISION to BROADCAST), review plan-first FYIs on critical-path rows,
unblock BLOCKED agents, and direct merge waves when READY milestones land. Log
every call as a DECISION entry; only true scope expansions or cost-profile
increases queue for <you>.
```

Cadence logic: workers 10m (loop is their safety net, not their engine),
orchestrator 5m → worst-case unblock latency ~15 min at half the churn.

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
3. Orchestrator writes a **resume packet** to its own INBOX: board state,
   pre-staged next actions, gotchas (ports, clock skew), open directives.
   Commit the bus repo as a snapshot.
4. Next session: read the resume packet → re-read the BROADCAST tail →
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
| B. Architecture | write Architecture.md | **archaeology session**: generate/refresh CLAUDE.md, map the existing seams and module ownership, then write a FEATURE-ARCH.md for the change — same sections, but "contract of record" = the EXISTING surface plus your deltas |
| C2. Ground truth | probe external APIs | **golden-master captures**: run the current system, save real request/response pairs and current behavior as fixtures; these become regression checks the agents must not break |
| C3. Freeze | freeze the new contract | pin the EXISTING contract as the baseline (snapshot the API surface/schemas); deltas to it are the only sanctioned changes; everything else changing = CONTRACT-CHANGE |
| C4. Phase 0 | scaffold + stubs | **seams audit first**: if two tracks must touch the same file, either refactor-first as a P0 task (create the seam, land it on main before fan-out) or serialize those rows — never let two agents share a file |
| C5. Bus | decisions-in-force | add explicit **"do not refactor / do not touch"** decisions — agents love improving adjacent code; name what's off-limits |
| D. Build | merge waves | every wave's verification includes the golden-master regression run, not just the new feature's checks |
| E. Close | acceptance | acceptance = new behavior works AND old behavior unchanged (golden masters pass) |

Extra staffing note: brownfield tracks are shaped by *seam boundaries*, not
layer boundaries — divide by "who owns which existing modules," and keep one
track for the riskiest shared refactor with everyone else scaffolding ahead
against its frozen interface.

## 8. Iterating on this template — the retro ritual

After every build (~15 min, while the bus is fresh):

1. In the orchestrator session:
   ```
   Retro time. Read ../<proj>-bus/ (BROADCAST timeline, TASKS ledger, git log)
   and answer: (1) wall-clock freeze→accepted; (2) # contract changes
   post-freeze (target: 0); (3) every stall >15 min and its cause; (4) every
   defect and WHICH stage caught it (packet gap? missing ground truth? missing
   smoke assertion?); (5) every QUESTION and its answer latency; (6) which
   guardrail fired and which was dead weight. Then propose concrete edits to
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
