# Token & Cache Efficiency Brief — bus-template loop workflow

**Audience:** the agent session tasked with folding these changes into
`WORKFLOW-TEMPLATE.md`, `HOW-TO-USE.md`, `bus/README.md`, `repo/COORDINATION.md`,
and the BOOTSTRAP skeleton. Read this whole brief first, then apply the edits in
§4. Ryan reviews the diff before it merges.

**Goal:** cut the token cost of the orchestrated `/loop` workflow **without
changing what makes it work** — the autonomy of the loops and the quality gates
(contract freeze, one-live-verification-before-DONE, independent merge-wave
verification, acceptance run). Every change below is additive hygiene or a
condition-triggered behavior; none weakens a gate.

---

## 1. Background — where the tokens actually go

Facts about how Claude Code sessions consume usage, which the design below
depends on:

- **Prompt caching is automatic and already working.** Claude Code manages
  cache breakpoints itself; recent sessions use up to a 1-hour cache TTL, so
  `/loop 5m` and `/loop 10m` cadences re-enter with a warm cache. Cached tokens
  count at roughly a tenth of uncached input.
- **Every loop firing re-sends the session's entire conversation.** A worker
  whose context has grown to ~150k tokens fires 6×/hour → ~90k token-equivalents
  per hour of pure re-reading *per agent, at full cache-hit rates*, before any
  real work. Multiply by N workers + a 12-firings/hour orchestrator and loop
  overhead rivals the build itself.
- **Cache invalidation is a prefix match.** Anything that changes the request
  prefix forces full-price re-processing of everything after it: switching
  models mid-session, adding/removing MCP servers (tool schemas sit at the very
  front of every request), editing CLAUDE.md mid-build (loaded into the prefix),
  and compaction (rewrites history → next firing re-caches everything at the
  write premium).
- **Auto-compaction is the hidden failure mode of long-lived workers.** A
  session that runs long enough gets compacted *involuntarily*: the harness
  chooses what survives, detail is lost possibly mid-row, and the whole cache is
  invalidated. This is strictly worse than a deliberate handoff at a boundary.

**Design principle:** quality in this workflow rests on the *process gates*
(frozen contract, verification waves, acceptance), which are
session-independent — not on any one session's memory. That's what makes the
optimizations below safe. The levers are: smaller per-firing context, fewer
firings, no invalidation events, and deliberate (never involuntary) amnesia.

---

## 2. The six changes (summary)

| # | Change | Lever | Cost to implement |
|---|--------|-------|-------------------|
| 1 | Git-delta bus checks — idle cycles near-free | smaller context | edit loop cards + bus protocol |
| 2 | Condition-triggered worker recycling via RESPAWN packet | avoid auto-compaction | new packet type + Phase D rules |
| 3 | No cache-invalidators mid-build (model, MCP set, root docs frozen) | no invalidation | guardrail lines |
| 4 | Subagents for file-heavy exploration | smaller context | bootstrap guardrail |
| 5 | Cadence: never tighter than needed; dynamic pacing when quiet | fewer firings | loop card wording |
| 6 | Rotate BROADCAST.md at phase boundaries | smaller context | bus protocol note |

Sequencing: 1, 3, 4, 5, 6 are unconditional hygiene — always on. 2 is a
**pressure valve** that only fires on genuinely long builds; on a short build
(HesOnFire-class, ~90 min) its trigger conditions never become true.

---

## 3. The worker-recycling policy in full (change #2)

This is the one with a real quality/efficiency tension, so the rules are
precise. Rationale first, then the policy.

### 3.1 Why it's safe — and why it's needed

A worker's accumulated context holds four kinds of knowledge that transfer
very differently to a fresh session:

1. **Recorded facts & decisions** (ANSWERs, DECISIONs, pinned ground truth) —
   already externalized on the bus / DEV-NOTES. Transfers losslessly.
2. **Learned environment quirks** — codifiable, but only if written down;
   today they die with the transcript.
3. **Tacit design context** — conventions the worker settled into and why.
   Transfers poorly *unless deliberately distilled*.
4. **In-flight working state** (mid-row, mid-debug) — transfers worst;
   the existing protocol already says pausing mid-task forces a HANDOFF.

Right after a row lands verified on main, nearly all remaining value is types
1–2 (already external) — the cheap moment for amnesia. Mid-row the ratio
inverts — never recycle there.

And the veteran doesn't live forever anyway: on a long build it hits
auto-compaction, which is worse than recycling on every axis (involuntary,
mid-stride, lossy on the harness's terms, cache-destroying). **The choice is
not veteran-vs-fresh; it's choose your amnesia point or let the harness choose
it.**

### 3.2 The rules

- **Asymmetric by role.** The **orchestrator is never recycled** — it is the
  designated context accumulator (Phase C runs in the session that later runs
  the build). Only workers recycle. This is also where the volume is: one
  orchestrator vs N workers.
- **Condition-triggered, not scheduled.** A worker recycles only when **all
  three** hold:
  1. **Clean boundary** — current row landed verified on main (or DONE +
     merge-wave complete), nothing in flight, inbox drained.
  2. **Context is heavy** — roughly past half the context window, or the
     session is approaching auto-compaction.
  3. **Meaningful work remains** in its track. One row from done → finish and
     stand down normally instead.
- **The distillation is the quality protection.** Before stopping its loop,
  the retiring worker writes a `RESPAWN` packet (skeleton in §3.3) into **its
  own inbox** — one deliberate turn converting ~150k tokens of transcript into
  ~2–3k tokens of curated notes, written by the only entity that knows what
  mattered, while it still knows. Any environment facts not yet in DEV-NOTES
  get pushed into DEV-NOTES in the same breath (existing same-commit rule).
- **Relaunch reuses existing mechanics.** The standard one-line launch card,
  unchanged; the fresh session's first cycle drains the inbox and finds the
  RESPAWN packet exactly as it would a BOOTSTRAP. Zero new protocol surface.
- **Trial before trusting.** First build with this policy: enable it on **one**
  worker (the most self-contained track) and compare its retro metrics against
  the veterans.

### 3.3 RESPAWN packet skeleton (add next to BOOTSTRAP/HANDOFF in the bus docs)

```markdown
# <UTC-ts> · <agent> · RESPAWN

**You are the `<agent>` agent** for `<proj>` — fresh session, same identity.
Worktree, branch, bus paths, and rows: unchanged (see original BOOTSTRAP,
kept in this inbox for the record). Read CLAUDE.md + this packet; the
transcript you don't have is summarized below — trust it over re-derivation.

## Conventions in force (and why)
- <convention the retiring session settled into; one line of rationale each>

## Map of what I built
- <file/module: one line on its job + any invariant the next session must not break>

## Environment facts learned this session
- <only facts NOT already in DEV-NOTES — and push them to DEV-NOTES now, same commit>

## Dead ends — do not retry
- <approach tried and abandoned; why>

## Next row
<ID> — <where to start; first concrete action>

RULES: nothing in this packet duplicates the bus, DEV-NOTES, or the docs —
pointers only. No transcript summary. If it's worth keeping, it goes in the
repo/bus, not here.
```

### 3.4 Retro additions (WORKFLOW-TEMPLATE §8, step 1)

Append two questions to the retro prompt:

- (7) Did any respawned worker re-ask an answered question, violate an
  established convention, or re-derive a recorded fact? (Each instance = a gap
  in the RESPAWN skeleton — fix the skeleton.)
- (8) Which sessions hit auto-compaction, and could a deliberate recycle at an
  earlier boundary have preempted it?

---

## 4. Concrete edits to make (checklist for the implementing agent)

### `WORKFLOW-TEMPLATE.md`
- [ ] New section (suggest between §5 and §6): **"Token & cache hygiene"**
  containing: the background facts from §1 above (condensed), the six-change
  table, and the full recycling policy from §3.
- [ ] §5 launch cards — worker card: first action each cycle is the git-delta
  check (see COORDINATION edit below); if nothing new and no row in progress,
  end the cycle without reading any bus file in full.
- [ ] §5 launch cards — add a line: workers on long heads-down rows may run
  `/loop` in dynamic (self-paced) mode and stretch to 20–30 min when the bus is
  quiet; never tighten cadence below the card's default hoping to "help the
  cache" — it only multiplies firings.
- [ ] §5 (or the new hygiene section) — guardrails: no `/model` switches in a
  running loop session (use a subagent for a different-model subtask); MCP
  server set frozen before launch, trimmed to what the build needs; CLAUDE.md /
  COORDINATION.md / ARCHITECTURE.md frozen during Phase D (doc refreshes are
  Phase E, after loops stop).
- [ ] §5 — subagent guardrail: file-heavy surveys (reading many files to answer
  one question) go to a subagent that returns the conclusion; the loop session's
  own context stays lean because it is re-sent every firing.
- [ ] §8 retro prompt — append the two questions from §3.4.
- [ ] §9 changelog — new entry describing this change set.

### `HOW-TO-USE.md`
- [ ] "Hard-won rules" — add: *commit the bus after every post* (enables delta
  reads; also improves the retro timeline), and the model/MCP/root-doc freeze
  rule in one line.
- [ ] Step 7 (launch) — sync the worker launch line with the delta-check-first
  wording.

### `bus/README.md` and `repo/COORDINATION.md`
- [ ] Message types (§4): add `RESPAWN` — pause packet's sibling: written to
  your OWN inbox at a deliberate recycle (conditions in WORKFLOW-TEMPLATE);
  distillation, not status dump; skeleton per §3.3 of this brief.
- [ ] Protocol rule: **commit the bus repo after every write** (post, TASKS
  edit, STATUS update). One-line commit messages are fine.
- [ ] Cycle procedure (§5 rule 1): the read-before-you-write step starts with
  `git -C <bus> log --oneline <last-seen-sha>..HEAD` + a glob of your inbox;
  read diffs (`git diff <sha> -- BROADCAST.md`) rather than whole files; track
  your last-seen SHA in your own STATUS file (new `last_seen:` field).
- [ ] BROADCAST rotation: at each phase boundary the orchestrator archives the
  feed to `BROADCAST-phase-<N>.md` and starts the live file fresh (header
  only). Git history + archives remain the full record.

### `bus/STATUS/_agent_.md`
- [ ] Add a `last_seen: <bus-sha>` line to the template.

### `bus/INBOX/_agent_/`
- [ ] Add `0000-00-00T0000Z-_agent_-RESPAWN.md` template file with the §3.3
  skeleton (parallel to the BOOTSTRAP template).

---

## 5. Explicitly out of scope (next up, separate effort)

- **Orchestrator & upfront-session context refinement.** The orchestrator and
  the Phase A/B/C sessions carry the largest contexts by design. Reducing what
  they load (who-reads-what routing, doc size, reconciliation mechanics) is the
  next optimization target — do not touch it in this change set.
- Any change to the verification gates, merge-wave protocol, or contract-freeze
  discipline. These are the quality backbone; this brief deliberately leaves
  them byte-identical.