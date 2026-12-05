# 0005: Provenance comes from the engine's dependency graph

- Status: accepted
- Date: 2026-11-30

## Context
Every computed value must be explainable ("why is AC 16?"). Expression libraries don't produce provenance.

## Decision
Formulas are small, one per target, with explicit `inputs`. The engine builds a dependency graph from `inputs`, evaluates in topological order, and records which rule produced each value from which inputs. The linter verifies `inputs` matches what the expression actually references.

## Consequences
Explanations are a graph walk. Cycles are detectable at load time. Authors and the compiler must keep formulas granular.
