# Agent Skills Config

Per-repo configuration the engineering skills read. Source of truth lives in `docs/agents/` at the repo root; this note summarizes it for vault navigation.

## Issue tracker

Local markdown. Issues and PRDs live under `.scratch/<feature-slug>/`. Triage state is a `Status:` line near the top of each issue file. Source: `docs/agents/issue-tracker.md`.

## Triage labels

Five canonical roles, default strings: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. Source: `docs/agents/triage-labels.md`.

## Domain docs

Single-context. One `CONTEXT.md` plus `docs/adr/` at the repo root. Source: `docs/agents/domain.md`.

## Consumer skills

- Tracker + labels: `to-issues`, `to-prd`, `triage`, `qa`
- Domain: `improve-codebase-architecture`, `diagnose`, `tdd`, `zoom-out`

## Related

- [[VerySeriousGameSPIN Index]]
- [[ADR Index]]
