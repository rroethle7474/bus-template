# <proj> — agent bootstrap (Claude Code)

**Read [`AGENTS.md`](./AGENTS.md) first — it is the canonical bootstrap for
all agents.** The read order, house invariants, frozen-contract list,
layout, Status section, and setup commands live there, once, tool-neutral
(Codex reads the same file natively). This file adds only what is
Claude-harness-specific:

- Your `BOOTSTRAP` (or `HANDOFF`/`RESPAWN`) packet is in the bus at
  `../<proj>-bus/INBOX/<you>/` — drain it first and follow its Read scope.
- Bus cycle mechanics (delta-first check, cursors, `tools/bus-status.ps1`,
  `tools/bus-post.ps1`) are in COORDINATION §5 and your launch card.
- Codex-wrapper workers: your packet's **Delegation** section governs
  `codex exec` dispatch — Codex never touches the bus.
