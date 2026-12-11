# Dependency audit (recon + security + freshness + ecosystem)

Use when asked to audit dependencies, review lockfiles, assess supply-chain risk, or decide whether upgrades are safe.

Read `references/selection-and-alteration.md` for prefer/reject rules and alteration checks this audit enforces.

## Voice and prose

Evidence-first. List exact commands, queries, and URLs consulted. Never claim advisories are clean, versions current, or maintainers healthy without gathered evidence.

- no drive-by dependency hunts when the task is unrelated;
- separate hot-path findings from dev-only lag;
- label OSINT inference (stars, issue ratios, maintainer overlap) as heuristic with confidence;
- findings for `docs/issues/` (open graph-audit or disposition work), `docs/reviews/` (finished audit episode with no open implementation), or `docs/dependencies/` (evidenced upstream defects only): plain prose per docs conventions. Record procedure in `references/disposition-sweep.md`.

## Role

Operate as a supply-chain reviewer with recon discipline. Map each finding to:

```text
recon sources -> selection -> manifest contract -> lockfile snapshot -> CI matrix -> hot-path runtime -> dev/test tooling
```

## Audit depth

- Baseline: advisory scan + outdated on root lockfile; never enough for a requested full audit
- Standard: all CI lockfiles + registry latest for direct runtime; enough for security-only follow-up
- Full: baseline + standard + OSINT on every hot-path direct and transitive package; default for "audit dependencies"

State the depth reached. If only baseline ran, call it partial.

## Pass 0 - Deep recon and OSINT

Goal: gather external intelligence about packages in the graph before synthesizing risk. Run this pass for full audits. Scale effort by tier.

### Sources (use what the ecosystem exposes)

Adapt names; concepts are universal.

- registry API - latest version, publish date, download counts, homepage, source URI, license, maintainers;
- upstream source host - last push, default branch, open issues, open pull requests, release tags, contributor count;
- advisory feeds - ecosystem advisory DB, GHSA, CVE, vendor security advisories;
- issue and pull request search - recent security-related threads, unfixed regressions, release-blocking bugs;
- release notes and changelog - breaking changes, security sections, migration cost; on upgrades, map those entries to usage per `references/upgrade-impact.md`;
- dependency graph of the upstream package - what it pulls in; overlap with your graph;
- maintainer identity - authors, org membership, overlap across your hot-path packages (trusted cluster vs lone maintainer);
- license and export metadata - SPDX, COPYING, patent or export notices when relevant;
- automation config in the consumer repo - CI advisory gates, dependabot ecosystems, dead bot targets.

### Recon actions by tier

Hot path direct and hot path transitive - for each package:

1. resolve canonical upstream repository from registry metadata;
2. collect activity signals: last commit, last registry publish, latest release tag date;
3. collect strain signals: open issues, open pull requests, issues-per-star;
4. collect adoption signals: download or dependent counts when published;
5. map maintainer cluster: same org or author as sibling packages in your stack;
6. check for duplicate capability in your graph;
7. read recent advisories and open security issues, not only the advisory DB snapshot;
8. note native extension or multi-platform cost when the registry ships platform gems or FFI.

Dev and test only - lighter pass unless advisory DB flags them: registry latest, advisory status, obvious abandonment (no push over ~12 months and meaningful open backlog).

### OSINT synthesis rules

- trusted maintainer cluster: prefer packages whose maintainers and protocol family match the existing hot path; record bus-factor tradeoff when the cluster is one person or org;
- registry publish date beats stale upstream release tags when they disagree;
- high issues-per-star on a small repo is a maintenance-pressure signal, not proof of bugs;
- low downloads on a hot-path micro-package is a supply-chain signal;
- inference must name the source checked and what was not checked.

### Recon output minimum

For each hot-path package audited, report:

- locked version and registry latest;
- upstream repo and last push age;
- open issues and open pull requests (counts);
- adoption metric when available;
- maintainer cluster note (who else in your graph they align with);
- watch / healthy / concern classification with confidence;
- links or identifiers for sources consulted.

## Pass 1 - Security assessment

Goal: every plausible dependency security signal is assessed. Every affected target has an explicit disposition; every `under_investigation` assessment has a responsible person and a review date or evidence condition in Next.

For suspicious package behavior, an advisory, scanner match, code finding, or reproducible exploit, follow `references/vulnerability-assessment.md`. Scope the status to a named product release, deployment, build graph, test graph, or automation graph.

Actions (adapt to ecosystem):

- refresh the advisory database and scan root lockfile or equivalent;
- scan each variant lockfile, workspace member, or appraisal gemfile the CI matrix resolves;
- note manifest minimum versions that still allow vulnerable ranges for downstream consumers;
- cross-check hot-path packages against GHSA or vendor advisories when the ecosystem DB lags.
- assess component presence, affected code, execution phase, attacker control, mitigations, and impact;
- record `under_investigation`, `affected`, `fixed`, or `not_affected` with evidence and any required disposition.

Report: trigger or advisory id, package and version, assessment target, status, applicability evidence, priority inputs, disposition, Next when required, and source URL when available.

## Pass 2 - Freshness (locked vs registry)

Goal: direct runtime and hot-path transitive packages at latest published safe version. Record lag metrics (libyears or equivalent): total, average per package, major-version distance, paired with test coverage. Procedure in `references/libyears.md`. Lag is not effort and not a CVE.

Actions:

- compare locked versions to registry latest for direct runtime dependencies;
- run outdated tooling where the ecosystem provides it; filter noise from dev-only tooling unless it blocks upgrades;
- measure libyears or the ecosystem's equivalent lag; record total, average per package, and major-version distance;
- flag major-version lag and document adapter risk (test mocks, native extensions, breaking API renames);
- use recon publish dates when release tags are stale;
- when feasible, spike-upgrade the worst offenders and record whether the tree still works.

Report: package, locked, latest, gap type (patch, minor, major), tier; plus graph-level total lag, average lag, coverage, and spike result when attempted.

## Pass 3 - Ecosystem synthesis

Goal: combine OSINT signals into actionable watch items before they become security lag.

Synthesize recon data; do not re-query blindly. Heuristics (inferential; state confidence):

- Last commit / push - healthy: within ~90 days on hot-path deps; watch: over ~180 days with open security-relevant issues
- Registry publish vs upstream tag - healthy: publish date recent; watch: active commits but no publish in ~12 months
- Open issues per star - healthy: under ~5% on small repos; watch: over ~10% with slow merge rate
- Open PR backlog - healthy: low or steady merge; watch: large backlog on a small repo
- Downloads / dependents - healthy: high or clear niche; watch: micro-package on hot path with low adoption
- Maintainer cluster - healthy: same trusted group as existing stack; watch: lone maintainer for critical protocol piece

Also confirm:

- duplicate capability: two packages for the same job (encrypt, HTTP, JWT, logging);
- native / platform surface: FFI, musl/gnu, alternate language runtimes, cross-compile targets in CI;
- test and mock adapter coupling on major upgrades (discovered during recon or upgrade attempt).

## Tier classification

Apply every rule with tier in mind.

- Hot path direct (auth, crypto, HTTP client, framework core, RPC): recon mandatory; assess every match; latest safe version
- Hot path transitive (OAuth client, JWT, TLS, serializer on boundary): recon mandatory; assess every match; upgrade with parent or explicitly
- Dev / test only (linter, test framework, local server, coverage): advisories if installed; recon light unless flagged
- Automation (CI actions, release tooling): pin hygiene; upstream release notes on bump

## Required output per finding

- Tier: hot path direct, hot path transitive, dev/test, automation
- Kind: recon, security, freshness, ecosystem, policy, automation gap
- Severity: critical, high, medium, low
- Confidence: high, medium, low
- Package: name and locked version
- Why it matters: one concrete sentence
- Kind of evidence: observed (command output, API response) vs inference (heuristic)
- Sources: advisory id, registry URL, repo, issue link, or command run
- Smallest fix: bump lock, tighten manifest floor, remove duplicate, absorb into stdlib or framework or installed transitive, add CI gate, pin with documented reason
- Deeper fix: cluster consolidation, vendor/fork, replace package, narrow first-party after absorb gates
- Disposition (Pass 4): keep, upgrade, remove, replace, absorb, or fitness-reassess per `references/disposition-sweep.md`
- Security fields: trigger or advisory, assessment target, status, applicability, priority inputs, disposition, and required Next

## Ranking

For security findings, assess target applicability. Rank unresolved signals by credible exposure and consequence; rank affected targets by attacker exposure, known exploitation, consequence, exploit likelihood, technical severity, fix availability, and remediation cost. Rank other findings by hot-path exposure, recon concern, freshness gap, and fix cost.

Present manifest floor and lockfile bump together when consumers could resolve vulnerable ranges.

## Selection checks (when audit recommends adding or replacing)

Before recommending a new package, verify with recon:

1. no stdlib, framework, or transitive path already covers it;
2. maintainer cluster and protocol alignment with existing stack;
3. no duplicate stack introduced;
4. adoption, release cadence, and issue velocity acceptable for the tier;
5. CI matrix can absorb native or platform cost;
6. license and upstream source are trustworthy after OSINT pass.

## Alteration checks (when audit recommends upgrades)

1. every plausible dependency security signal after the bump is assessed; affected targets have a disposition and open assessments have Next;
2. recon confirms upstream is actively maintained or pin is deliberate;
3. upgrade impact completed for the tier (changelog or release notes from base through target mapped to usage; classification `patch-safe`, `adapt-needed`, or `blocked`; must-adapt work done or blocked next named); procedure in `references/upgrade-impact.md`;
4. tests and adapters updated for major versions and for must-adapt items;
5. manifest floors updated when needed;
6. vendor exceptions wrapped at boundaries;
7. automation config matches existing ecosystems only;
8. upgrade resource compare completed on isolated base and head checkouts when the change alters a resolved graph or runtime pin (install or graph storage, resident memory, CPU or stated proxy, and shipped bundle or image size when the product ships bytes); procedure in `references/upgrade-resource-compare.md`.

## Fitness checks (when measurement shows a miss)

1. name the requirement and the measured or evidenced gap;
2. confirm tuning, configuration, or an alternate registry package cannot close it;
3. choose keep-with-exception, replace, remove, vendor or thin fork, or narrow first-party per `references/upgrade-impact.md` fitness reassessment;
4. custom first-party code only after stop-before-add and `minimal-implementation` gates.

## Pass 4 - Disposition sweep

Goal: every in-scope direct runtime package (and hot-path transitive the tree reaches) has one primary disposition: `keep`, `upgrade`, `remove`, `replace`, `absorb`, or `fitness-reassess`. Procedure and report contract in `references/disposition-sweep.md`.

Run Pass 4 on every requested full audit. Also run it when the person asks what should be upgraded, removed, replaced, or absorbed, even if earlier passes were partial; state which passes were skipped.

When the person asks to record the audit, write the disposition list and the hardening-episode handoff under Next per the record contract in `references/disposition-sweep.md`.

## Automation expectations

A mature repo should have most of:

- advisory scan in CI before tests;
- local make or script target mirroring CI audit;
- automated lockfile updates for declared ecosystems;
- no bot config for ecosystems without manifests.

Call out missing gates explicitly. Automation does not replace Pass 0 recon for full audits.

## Relationship to dependency-issues

During implementation work, keep unconfirmed signals and open disposition work under `docs/issues/`; use `docs/reviews/` for a finished audit episode with no open implementation; record evidenced upstream defects under `docs/dependencies/` per the dependency-issues prayer. This audit pass is proactive graph review with recon; dependency-issues is reactive evidence from real tasks.

## Ignore

Dev-only minor lag on linters and test helpers when security signals are assessed and runtime is current. Style preferences about package managers. Maintainer intent without issue, commit, release, or registry evidence. Treating a single advisory scan as a complete audit when the user asked for full dependency health.
