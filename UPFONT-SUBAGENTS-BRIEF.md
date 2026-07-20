# Upfront-Phase Subagents Brief — cutting planning-session context without cutting quality

**Audience:** the agent session folding these changes into the bus-template
(same style as `TOKEN-EFFICIENCY-BRIEF.md`, which this builds on — that brief
covered Phase D loop hygiene; this one covers the upfront phases: Phase B
architecture/archaeology and Phase C planning). Read this whole brief, then
apply the edits in §6. Ryan reviews the diff before it merges.

**Problem being solved:** the orchestrator/planning sessions run on the most
capable (most expensive) model and go 0 → ~100k tokens within minutes of Phase
C starting. Much of that spike is bulk material read once to extract a
conclusion — and every token of it is then re-sent (cached, but not free) on
every loop firing for the rest of the build.

**Goal:** move the *read-once bulk* out of the expensive planning context and
onto cheap, disposable subagent contexts — while explicitly protecting the two
things that make the upfront process work: the orchestrator as context
accumulator, and the authorship-separation reconciliation in C1.

---

## 1. The core rule: working set vs. read-once

Everything in this brief follows from one test, applied **before the
orchestrator (or architecture session) reads anything sizable**:

> **"Will I need to re-reason over the raw content later, or only its
> conclusions?"**

- **Working set** (re-reasoned over repeatedly) → read it into the main
  session. This is an *investment*, not waste: it's cached after first read
  and it's why the orchestrator can answer QUESTIONs decisively hours later.
  Working set includes: the brief, Architecture.md, the mock **README**,
  decisions-in-force, DEV-NOTES, TASKS, this template.
- **Read-once bulk** (only conclusions needed) → dispatch a subagent; the main
  session receives the distilled result. Read-once bulk includes: raw API
  payloads from ground-truth probes, existing-codebase file contents, the
  mock's *source code*, dependency-install and server-boot logs,
  golden-master capture output.

Rationale for why this is safe: the orchestrator pays full price to ingest
bulk, then ~0.1× on **every subsequent firing forever**, for content it will
never look at again. Moving it to a subagent costs one disposable context and
returns only the conclusion.

---

## 2. Model asymmetry — run exploration subagents on a cheaper tier

The planning session runs on the strongest model because synthesis,
reconciliation, and contract drafting are where it earns its cost. Probe /
survey / capture work is mechanical — it does not need that tier.

Claude Code subagents can run a **different model than the parent session**.
Define project subagents as files in the product repo's `.claude/agents/`
directory; the frontmatter's `model:` field pins the tier:

```markdown
---
name: ground-truth-probe
description: Probe one external dependency for real, pin observed facts, save a fixture.
tools: Bash, Read, Write, Glob, Grep, WebFetch
model: sonnet
---
<system prompt for the agent — see the cards in §4>
```

`model:` accepts `sonnet`, `haiku`, `opus`, or `inherit`. Defaults for this
template:

| Subagent | Model | Why |
|---|---|---|
| ground-truth-probe | `sonnet` | Mechanical but must transcribe facts exactly |
| archaeology-mapper | `sonnet` | Reading + summarizing code structure |
| golden-master-capture | `haiku` or `sonnet` | Run + record; near-zero judgment |
| mock-readme-auditor | `sonnet` | Careful diffing of behavior vs. doc |
| env-sanity-runner | `haiku` | Boot servers, report pass/fail + gotchas |

The savings multiply: bulk tokens leave the expensive session's *persistent*
context AND run on a cheaper model's *disposable* context.

Setup step (add to HOW-TO-USE checklist): copy the agent card files from the
template's `repo/agents/` into the product repo's `.claude/agents/` during
step 2, alongside COORDINATION.md and CLAUDE.md.

---

## 3. The one place NOT to delegate: C1 reconciliation

The mock-vs-architecture reconciliation stays **raw, in the orchestrator's
own context**. The conflicts between the two artifacts ARE the decision list,
and they are findable precisely because the orchestrator reads both artifacts
unmediated, having authored neither (the authorship-separation rule). A
summarizing subagent inserts a third author between — and summaries resolve
small conflicts *silently*, which is the exact failure the rule exists to
prevent. Both artifacts are working-set anyway (the orchestrator references
them all build long), so there's no token win to be had.

Permitted, optional addition: after the orchestrator produces its own conflict
list, a subagent may independently produce a *candidate* list as a
completeness check — additive, never substitutive. Any conflict the subagent
found that the orchestrator missed gets adjudicated by the orchestrator
against the raw artifacts.

---

## 4. The subagent cards

Each card below is the body of a `.claude/agents/<name>.md` file (frontmatter
per §2). Every card ends with an **output contract** — the subagent's final
message must follow it, because the parent session acts on that message alone.

### 4.1 `ground-truth-probe` (Phase C2 — the biggest win)

> You probe ONE external dependency for real — an API, a library, a scrape
> target, or a surface of an existing system — and pin what you actually
> observe. Facts, not guesses; you run it, you don't read docs about it
> (docs may be consulted for auth/setup only).
>
> Procedure:
> 1. Run the dependency for real. Capture full raw output.
> 2. **Save the raw sample to disk FIRST** as the fixture source, at the
>    path the dispatch message specifies — before any summarizing. Include
>    edge rows/cases if you can elicit them.
> 3. Pin the observed facts: exact column/field names, dtypes, encodings,
>    payload shapes, pagination/auth quirks, timeout behavior, edge rows.
>    **Every pinned fact must carry a verbatim excerpt from the raw output**
>    — quote, don't paraphrase.
> 4. Propose 1–3 smoke assertions for the facts most likely to bite
>    (per the template's pinned-fact + regression-check rule).
>
> OUTPUT CONTRACT — return exactly:
> - `## Pinned facts` — DEV-NOTES-ready bullets, each with its verbatim excerpt
> - `## Fixture` — path(s) written, one line on what each contains
> - `## Proposed smoke assertions` — 1–3, runnable form
> - `## Anomalies & surprises` — anything weird, inconsistent, or
>   docs-contradicting. **Never leave this empty-and-silent**: if genuinely
>   nothing surprised you, say what you checked for and didn't find.
>   (Precedent: mojibake in real data survived two verifications because the
>   summary path was clean — weirdness hides in raw detail; your job is to
>   surface it, not smooth it.)

Dispatch note for the orchestrator: one probe subagent per external
dependency, **dispatched in parallel** — this also compresses Phase C
wall-clock. The orchestrator reviews the pinned-facts blocks, writes/approves
the DEV-NOTES entries, and never ingests raw payloads.

### 4.2 `archaeology-mapper` (brownfield Phase B, §7)

> You map ONE subsystem of an existing codebase (the dispatch message names
> the directory/module scope). Read whatever you need — your context is
> disposable; your conclusions are not.
>
> OUTPUT CONTRACT — return exactly:
> - `## Seam map` — for each module in scope: path, its ONE job (one line),
>   inbound/outbound dependencies that cross the subsystem boundary
> - `## Ownership candidates` — how this subsystem would split into agent
>   tracks; which files two tracks would BOTH need to touch (seam conflicts)
> - `## Contract surface` — any API/schema/type this subsystem exposes that
>   the rest of the system depends on (candidate frozen-contract entries)
> - `## Risks & rot` — dead code, drifted docs, surprising couplings

Dispatch note: one mapper per subsystem, in parallel. The archaeology session
synthesizes the seam maps into the CLAUDE.md refresh + FEATURE-ARCH.md without
holding file contents. For targeted follow-ups ("what exactly does
`auth/session.py` do?") it dispatches a narrow follow-up rather than reading
broadly itself.

### 4.3 `golden-master-capture` (brownfield C2, §7)

> You run the CURRENT system and record its behavior as regression fixtures.
> You do not judge the behavior — current behavior IS the spec, bugs and all.
>
> Procedure: exercise each surface the dispatch message lists; save real
> request/response pairs (or CLI/UI transcripts) as fixture files; note exact
> invocation needed to replay each.
>
> OUTPUT CONTRACT — return exactly:
> - `## Capture index` — one line per capture: surface, fixture path, replay
>   command
> - `## Behavioral notes` — anything non-obvious required to reproduce
>   (ordering, state setup, timing)
> - `## Anomalies & surprises` — same rule as the probe card: never
>   empty-and-silent

### 4.4 `mock-readme-auditor` (Phase B→C boundary)

> You audit the design mock's handoff README against the mock's SOURCE. The
> planning sessions read only the README; your job is to find what the source
> encodes that the README fails to state.
>
> Read the mock source in full. For each behavior, token, formula, or edge
> case present in source but absent/contradicted in the README, record it.
>
> OUTPUT CONTRACT — return exactly:
> - `## Gaps` — one bullet per finding: what the source does, where
>   (file:line), and what the README says (or fails to say)
> - `## Contradictions` — README says X, source does Y
> - `## Verdict` — one line: README is faithful / README needs the above
>   folded in before Phase B consumes it

Dispatch note: run this once, right after Phase A delivers. Findings get
folded into the README (or logged as explicit open decisions) BEFORE the
architecture session and the reconciliation consume it — so C1 still operates
on two clean, complete artifacts.

### 4.5 `env-sanity-runner` (Phase C4)

> You verify the development environment actually runs, so N build agents
> don't each rediscover the same quirks. Boot every dev server / toolchain
> the dispatch message lists, from a clean state, following only what the
> repo's own docs say (that's part of the test).
>
> OUTPUT CONTRACT — return exactly:
> - `## Result` — per component: PASS/FAIL, the exact command that worked
> - `## Gotchas` — every deviation from the documented path needed to get to
>   PASS (these become DEV-NOTES / bootstrap-packet environment facts)
> - `## Logs` — path to saved full logs on disk (do NOT inline them)

### 4.6 Seams audit (brownfield C4) — reuse `archaeology-mapper`

The seams audit ("if two tracks must touch the same file, refactor-first or
serialize") is a dispatch of the archaeology-mapper cards' `## Ownership
candidates` sections across the affected subsystems — no separate card
needed. The orchestrator merges the seam-conflict lists and makes the
refactor-first/serialize call itself (that's a decision, not exploration).

---

## 5. What changes in the Phase C flow (summary)

Shape is unchanged: the orchestrator still runs C1 raw, still drafts the
contract itself in C3 from DEV-NOTES, still fills the bus in C5. What changes
is that C2 and the brownfield preludes become **dispatch-and-review** instead
of do-it-inline:

| Step | Before | After |
|---|---|---|
| C2 ground truth | orchestrator probes inline, raw payloads in context | parallel `ground-truth-probe` subagents; orchestrator reviews pinned-facts blocks → DEV-NOTES |
| §7 archaeology | one session reads the codebase | parallel `archaeology-mapper` fan-out; session synthesizes seam maps |
| §7 golden masters | captures inline | `golden-master-capture` subagent(s); orchestrator gets the index |
| Mock ingestion | README (+ sometimes source) | README only; `mock-readme-auditor` closes the gap once, upfront |
| C4 env sanity | boot logs in context | `env-sanity-runner`; PASS/FAIL + gotchas only |
| C1 reconciliation | raw, in-context | **unchanged — deliberately** (§3) |

Expected effect: the 0→100k Phase C spike drops to roughly half for
greenfield (more for brownfield), and what remains is almost entirely working
set the accumulator *should* hold. The quality risk concentrates in exactly
one place — fidelity of probe/capture summaries — and is fenced three ways:
raw-fixture-to-disk-first, verbatim excerpts per pinned fact, and the
mandatory anomalies section, with the existing smoke-assertion rule as
backstop.

---

## 6. Concrete edits to make (checklist for the implementing agent)

### New directory: `repo/agents/`
- [ ] Create `repo/agents/ground-truth-probe.md`, `archaeology-mapper.md`,
  `golden-master-capture.md`, `mock-readme-auditor.md`,
  `env-sanity-runner.md` — frontmatter per §2 (name, description, tools,
  model), body from the §4 cards.
- [ ] Add a `repo/agents/README.md` one-pager: what these are, that they get
  copied to the product repo's `.claude/agents/`, and the working-set /
  read-once rule as the dispatch test.

### `WORKFLOW-TEMPLATE.md`
- [ ] Token & cache hygiene section (added by TOKEN-EFFICIENCY-BRIEF): append
  the **working-set vs. read-once rule** (§1) and the **model-asymmetry
  table** (§2) — these generalize the existing "subagents for file-heavy
  exploration" guardrail.
- [ ] §2 Phase A: add the `mock-readme-auditor` step — run once when the mock
  lands; fold gaps into the README (or open decisions) before Phase B reads it.
- [ ] §4 C1: add the do-not-delegate rule (§3), including the optional
  additive candidate-conflict check.
- [ ] §4 C2: rewrite as dispatch-and-review — one `ground-truth-probe` per
  external dependency, dispatched in parallel; orchestrator reviews
  pinned-facts blocks into DEV-NOTES; raw payloads never enter the
  orchestrator context. Keep the existing rules (facts-not-guesses,
  same-commit updates, smoke assertions) verbatim — they now bind the probe
  cards' output.
- [ ] §4 C4: env sanity run goes through `env-sanity-runner`; note that
  worktrees are still cut last, unchanged.
- [ ] §7 brownfield table: Phase B row → archaeology via parallel
  `archaeology-mapper` fan-out; C2 row → `golden-master-capture`; C4 seams
  audit → merge mapper `Ownership candidates` outputs (§4.6).
- [ ] §8 retro prompt: append question (9): *"Did any defect trace back to a
  fact a subagent summarized away? If yes, tighten that card's output
  contract."*
- [ ] §9 changelog: new entry for this change set.

### `HOW-TO-USE.md`
- [ ] Setup checklist step 2: also copy `repo/agents/` → product repo
  `.claude/agents/`.
- [ ] Hard-won rules: add one line — *"Planning sessions dispatch read-once
  bulk (probes, code surveys, captures, boot logs) to cheap-model subagents;
  they read conclusions, not payloads. Exception: C1 reconciliation is always
  raw."*

### Out of scope for this change set
- Phase D worker behavior (covered by TOKEN-EFFICIENCY-BRIEF, already
  implemented).
- Any change to C1's mechanics beyond the do-not-delegate note, the contract
  freeze (C3), merge-wave protocol, or verification gates.