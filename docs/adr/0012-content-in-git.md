# 0012: Rulesets, conventions, corrections and gold characters live in git

- Status: accepted
- Date: 2026-11-30

## Context
Ruleset versions, review diffs and correction history need versioning. Building a content database for the POC would be premature.

## Decision
`content/<ruleset>/` holds the compiled ruleset JSON, `conventions.md`, correction records and gold characters. Git provides versioning; PRs are the review diff. Rulebook PDFs are **not** committed; they live in the KB source bucket.

## Consequences
Free history and diffs. Moving content into a database becomes necessary once users edit rulesets in the app (post-POC).
