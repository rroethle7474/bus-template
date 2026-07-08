# Potential Changes: Reduce Agent Context Bloat

> **Adoption record (2026-07-08, reviewed against unusual-whales build data —
> 65KB ARCHITECTURE.md, 42KB final BROADCAST.md):** #2, #3, #5 adopted as
> written; #1 adopted in trimmed form (`RUNBOOK.md` = standing resume packet
> written at new step C6, refreshed by the handoff drill — unified with the
> existing resume-packet concept rather than a separate artifact); the
> low-priority "lightweight script" idea was promoted and shipped as
> `bus/tools/bus-status.ps1`. #4 (split WORKFLOW-TEMPLATE) deferred:
> orchestrator-only, once-per-build read — savings don't justify the churn
> yet. Details in WORKFLOW-TEMPLATE.md changelog v1.6.

This note captures potential improvements to the bus-template architecture after
reviewing the current repo structure. The bus layout itself is compact and
well-scoped; the main context-bloat risks come from session launch/read
protocols and from long-running orchestrator sessions accumulating too much
history.

## Summary Assessment

The architecture has good fundamentals:

- Directed `INBOX/<agent>/` files keep must-see messages scoped.
- `STATUS/<agent>.md` avoids write contention and gives a compact heartbeat.
- `TASKS.md` is a single shared ledger.
- The bus lives outside worktrees, which is the right shape for real-time
  coordination across branches.
- Worker bootstrap packets are currently small.

The likely context-bloat sources are:

- The orchestrator is instructed to read and retain everything from planning
  through build execution.
- Every worker session is told to read full source-of-truth docs.
- `BROADCAST.md` is append-only but has no explicit cursor, so agents may
  reread too much history.
- `WORKFLOW-TEMPLATE.md` is becoming both active procedure and historical
  process archive.

## Recommended Changes

### 1. Split Orchestrator Planning From Build Execution

Current risk:

`WORKFLOW-TEMPLATE.md` says the Phase C orchestrator session gets everything
and later runs the build. That produces strong continuity, but it also
front-loads a lot of context before Phase D even starts.

Potential change:

Have Phase C produce a compact build packet, then allow Phase D to start in a
fresh orchestrator session from that packet.

Suggested artifact:

```text
ORCHESTRATOR-RUNBOOK.md
```

Recommended contents:

- Decisions in force.
- Frozen contract files.
- Ownership map.
- Active TASKS rows and READY milestones.
- Merge-wave rules.
- Known environment facts.
- Current bus paths.
- Open risks or unresolved questions.

Expected benefit:

The build orchestrator starts from a durable, reviewed summary rather than a
large planning session context.

### 2. Replace Mandatory Full-Doc Reads With Targeted Reads

Current risk:

`repo/CLAUDE.md` currently tells agents to read `ARCHITECTURE.md` and
`COORDINATION.md` in full before doing anything. That is safe, but it scales
poorly as architecture docs grow.

Potential change:

Make `CLAUDE.md` or an added `AGENTS.md` the compact mandatory session-start
file. It should route agents to only the sections they need.

Suggested wording:

```markdown
Before working, read:

1. This file.
2. COORDINATION.md sections 3-6.
3. ARCHITECTURE.md sections for:
   - your owned paths,
   - the frozen contract,
   - relevant data/API surfaces,
   - current decisions or non-goals.
4. Your BOOTSTRAP or HANDOFF packet in the bus.

Do not read the full architecture document unless your task crosses ownership
boundaries, touches contract files, or you are explicitly asked to do a review.
```

Expected benefit:

Workers keep enough project context to stay safe without repeatedly loading the
entire architecture.

### 3. Add a Broadcast Cursor to Agent Status

Current risk:

`BROADCAST.md` is append-only. The instructions say to read new entries, but
there is no explicit state for what each agent has already seen.

Potential change:

Add a `last_seen_broadcast` field to `STATUS/<agent>.md`.

Suggested status shape:

```markdown
# <agent>
state:        working
last_updated: <real UTC>
branch:       agent/<agent> @ <short-sha>
working_on:   <TASKS row>
blocked_on:   -
ready:        -
last_seen_broadcast: <UTC heading or line marker>
```

Loop behavior:

- Read `BROADCAST.md` only from the last seen heading onward.
- Update `last_seen_broadcast` after processing entries.
- During resume or uncertainty, read the last 20-50 broadcast entries instead
  of the full file.

Expected benefit:

Long builds do not force every worker to repeatedly ingest the entire broadcast
history.

### 4. Split Active Workflow From Retrospective History

Current risk:

`WORKFLOW-TEMPLATE.md` is useful but increasingly serves two purposes:

- Active operating procedure.
- Historical changelog, gotchas, and build retros.

At roughly 35 KB today, it is not huge, but it is likely to keep growing.

Potential change:

Split it into active and archival files.

Suggested structure:

```text
WORKFLOW.md             # current active procedure only
GOTCHAS.md              # accumulated operational gotchas
RETROS.md               # changelog and post-build lessons
WORKFLOW-TEMPLATE.md    # optional umbrella or deprecated compatibility pointer
```

Expected benefit:

New sessions can load the active workflow without also loading every historical
lesson. The historical material remains available when needed.

### 5. Make Worker Bootstrap Packets More Explicitly Scoped

Current state:

The bootstrap packet is compact and useful. It already includes identity,
worktree, task rows, ownership, and environment facts.

Potential enhancement:

Add an explicit "Read scope" section to each worker bootstrap.

Suggested section:

```markdown
## Read scope

Required:
- CLAUDE.md
- COORDINATION.md sections 3-6
- ARCHITECTURE.md sections <specific sections>
- DEV-NOTES.md facts <specific facts>

Do not load:
- unrelated architecture sections
- archived retros
- other agents' inboxes
- full BROADCAST history unless resuming from uncertainty
```

Expected benefit:

The orchestrator can tailor each worker's context budget to the actual task.

## Lower Priority Ideas

- Add `bus/SUMMARY.md` as a periodically refreshed compact board state for
  resumed orchestrator sessions.
- Add a `bus/ARCHIVE/` folder and move old handled bootstrap or handoff packets
  there after close-out.
- Add a lightweight script that prints only:
  - pending inbox files,
  - recent broadcast tail,
  - task rows not done,
  - stale statuses.
- Add an explicit "context budget" note to bootstraps, such as "load only files
  required for this row unless blocked."

## Proposed Review Questions

- Should Phase D always start from a fresh orchestrator session, or only when
  Phase C exceeds a certain size?
- What sections of `ARCHITECTURE.md` are safe to make mandatory for all agents?
- Should `last_seen_broadcast` be a timestamp, heading string, byte offset, or
  line number?
- Should process history stay in this repo, or should completed retros be
  archived outside the active template?
- Should Codex and Claude Code get separate bootstrap files, or should one
  tool-neutral `AGENTS.md` route both?

## Suggested Implementation Order

1. Add `last_seen_broadcast` to the status template and loop instructions.
2. Add a `Read scope` section to the bootstrap template.
3. Relax mandatory full-doc reads in `CLAUDE.md`.
4. Introduce an `ORCHESTRATOR-RUNBOOK.md` or resume packet template.
5. Split `WORKFLOW-TEMPLATE.md` into active workflow and archives.

