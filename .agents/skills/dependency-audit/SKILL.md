---
name: dependency-audit
description: >-
  Select, alter, and audit third-party dependencies with advisory scans,
  target-scoped vulnerability assessments, and deep recon/OSINT. Use when
  adding, replacing, or removing packages; when asked to audit, review, or
  harden dependency graphs, lockfiles, or manifests; when asked what should
  be upgraded, removed, replaced, or absorbed into stdlib, framework, or
  narrow first-party code; when asked to record a dependency or graph audit;
  or when ordinary work surfaces suspicious package behavior, an advisory, a
  scanner match, or a plausible vulnerability or exploitation signal involving
  a package. Includes freshness lag (libyears or equivalent), upgrade impact
  (changelog mapped to usage), before/after upgrade resource comparison
  (CPU, memory, storage, bundle or image size), disposition sweep (keep,
  upgrade, remove, replace, absorb, fitness-reassess), and fitness
  reassessment when a dependency no longer meets named requirements.
---

# Dependency audit

Use when adding, changing, or removing a direct dependency; when asked for a supply-chain review, lockfile health check, or whether dependencies are safe and current; when asked what should be upgraded, removed, replaced, or absorbed; when asked to record that audit; when ordinary work exposes a plausible vulnerability or exploitation signal involving a package; or when measured load or a named requirement shows a dependency no longer fits.

Choose the smallest matching path:

- for suspicious package behavior, an advisory, scanner match, code finding, or reproducible exploit, read `references/vulnerability-assessment.md` first; stop after that assessment unless the user requested a full audit or the disposition requires graph work;
- for adding, changing, replacing, or removing a dependency, read `references/selection-and-alteration.md` and `references/upgrade-impact.md`; when the change alters a resolved lockfile graph or runtime pin, also read `references/upgrade-resource-compare.md`;
- for fitness failure under load or against a named requirement, read `references/upgrade-impact.md` (fitness reassessment) before replace, remove, or custom work;
- for a requested graph, lockfile, or supply-chain audit, read `references/dependency-audit.md`; read `references/libyears.md` when reporting maintenance lag; read `references/disposition-sweep.md` for Pass 4 (keep / upgrade / remove / replace / absorb / fitness-reassess) and the record contract;
- when the person asks only for upgrade, remove, replace, or absorb candidates without a full recon pass, read `references/disposition-sweep.md` and still run freshness and usage checks needed to justify each disposition; state partial depth when Pass 0 through Pass 3 were skipped.

## Quick reference

```text
observed security signal -> target-scoped assessment -> durable record
dependency change -> selection and alteration -> upgrade impact -> upgrade resource compare
fitness failure -> upgrade impact reassessment -> replace|remove|narrow first-party
requested full audit -> recon (OSINT) -> security -> freshness -> ecosystem -> disposition sweep -> record when asked
disposition record Next -> hardening episode when follow-on work is wanted
```

Tool-only output (advisory scanner alone, outdated list alone) is a partial audit. State that explicitly when depth was limited.

Classify each package: hot path, transitive on hot path, dev or test only.

For security findings, decide target applicability before priority. Separate observed facts from inference.
