# 0002: The engine owns state and math; the AI only proposes

- Status: accepted
- Date: 2026-11-30

## Context
LLMs drift on arithmetic and invent rules. A character sheet must be correct and explainable.

## Decision
All game math and validation live in a pure, deterministic engine. The AI agent proposes changes as events; the engine validates; the user confirms. The agent has no write path that bypasses this.

## Consequences
Correctness is testable with ordinary unit tests. The engine must handle "unknown rule" explicitly (`unresolved`) rather than letting the AI fill gaps silently.
