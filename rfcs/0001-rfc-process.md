# RFC 0001: RFC process

- Type: Procedural
- Status: Stable
- Created: 2026-12-11
- Author: Andrei Makarov

## Summary

This repository uses numbered RFCs under `rfcs/` for user-facing contract changes. Claim `rfcs/ids/NNNN` before writing `rfcs/NNNN-slug.md`. Copy `rfcs/0000-template.md`. Omit unused headers and empty sections.

## Motivation

Shared library changes need a durable design record before API surface grows.

## Guide-level explanation

1. Claim an id file with the kebab slug.
2. Write the RFC from the template.
3. Open a pull request titled `rfc: NNNN short title`.
4. Implementation pull requests cite `RFC-NNNN`.

## Reference-level explanation

Statuses follow the house map: Draft, Experimental, Proposed, Stable, Final, Deferred, Rejected, Superseded, Obsolete. Product RFCs fill Summary, Motivation, Guide-level explanation, Reference-level explanation, Drawbacks, Rationale and alternatives, Prior art, and Unresolved questions. Version numbers belong in changelogs.

## Unresolved questions

None.
