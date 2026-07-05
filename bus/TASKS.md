# TASKS — the work ledger

Claim **before** you build: set your row's Status to `in-progress (<you>)`
(COORDINATION.md §5 rule 3). Claim coarsely — a whole row, not sub-items.
Read → edit only your row → write. Status values: `todo` · `in-progress` ·
`blocked` · `in-review` · `done` · `done + on main (@sha, pushed)`.

Agent assignment: <agent-1>, <agent-2>, … = <toolchain> (bootstrap via
`CLAUDE.md` + the BOOTSTRAP packet in each agent's INBOX).

---

## Decisions in force (Ryan, <date>) — do not re-ask these

- **D1 <topic>:** <decision>.
- **D2 <topic>:** <decision>.
- **v1 scope:** <what ships>. **Deferred:** <what explicitly does not — name it
  so nobody builds it by accident>.

## Overlap policy — scaffold-ahead is the default

Blocked-on-integration ≠ blocked-on-start. The contract on `main` is frozen:
build against it immediately with mocks/fixtures/in-memory stand-ins, then swap
to live surfaces when the matching `READY` lands on BROADCAST. Rebase onto
`main` before starting.

## READY milestones (post to BROADCAST exactly as named)

| Milestone | Emitted by | Unblocks |
|-----------|-----------|----------|
| `READY: <milestone-1>` | <task-id> | <task-ids> |

---

## Phase 0 — scaffold + contract freeze (blocking)

| ID | Task | Owner | Depends on | Status | Notes |
|----|------|-------|-----------|--------|-------|
| P0 | Repo scaffold + contract freeze | (shared) | — | todo | blocks everything |

## Phase 1 — foundation (everyone starts here)

| ID | Task | Owner | Depends on | Status | Notes |
|----|------|-------|-----------|--------|-------|
| A1 | <task> | <agent> | contract | todo | emits `READY: <milestone>` |

## Phase 2 — integration wave

| ID | Task | Owner | Depends on | Status | Notes |
|----|------|-------|-----------|--------|-------|

## Phase N — ship it (production packaging + deploy runbook + hardening)

| ID | Task | Owner | Depends on | Status | Notes |
|----|------|-------|-----------|--------|-------|
| E1 | Production packaging (images, prod compose, env/secrets, healthchecks, volumes) | <deploy-agent> | — | todo | |
| E2 | SERVER-SETUP.md runbook (exact click/SSH steps; auth wall BEFORE sharing the URL) | <deploy-agent> | E1 | todo | Ryan executes; agents never handle credentials |
| E3 | Deploy behind the auth wall | ryan | E1, E2 | todo | |
| E4 | Device validation | ryan | E3 | todo | |
| F3 | Docs refresh — CLAUDE.md/ARCHITECTURE describe shipped reality | ryan(orchestrator) | all merged | todo | always ends up needed |

## Deferred (post-v1 — do not build now)

| Task | Owner | Notes |
|------|-------|-------|

---

**Critical path:** <spell it out — which rows chain into the end-to-end demo>.
