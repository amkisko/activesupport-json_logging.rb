# Disposition sweep

Use with the dependency-audit skill on a requested full graph audit, or when
the person asks what should be upgraded, removed, replaced, or absorbed into
stdlib, the framework for this tree, an installed transitive, or narrow
first-party code. Freshness lag stays in `libyears.md`. Changelog usage maps
stay in `upgrade-impact.md`. Advisories stay in `vulnerability-assessment.md`.
Fitness under measured load stays in `upgrade-impact.md` fitness reassessment.

## Scope

Run for every direct runtime dependency. Also run for hot-path transitive
packages the tree reaches. Dev and test only: sweep when the person asked for
a full audit or when an advisory or unused-duplicate signal appears; otherwise
skip and say so.

## Disposition values

Assign exactly one primary disposition per package:

- `keep` - current version fits; pin has a documented reason when not at latest
  safe registry version;
- `upgrade` - move toward latest published safe version; run upgrade impact
  (and upgrade resource compare when the resolved graph or runtime pin moves);
- `remove` - unused, or a duplicate capability another graph node already
  covers;
- `replace` - keep the job, change package (maintainer cluster, protocol
  alignment, or fitness);
- `absorb` - drop the package because stdlib, the framework for this tree, an
  installed transitive, or narrow first-party code already covers the used
  surfaces;
- `fitness-reassess` - measured load or a named requirement shows a miss; run
  fitness reassessment before choosing keep-with-exception, replace, remove,
  vendor or thin fork, or narrow first-party.

`absorb` is not "rewrite in-house by default". Prefer stdlib or framework, then
installed transitive, then narrow first-party. Custom first-party code stays
last and still passes stop-before-add and `minimal-implementation`. OpenSSF
guidance treats reinvention as its own defect surface; do not prefer custom
for control alone.

When the person says "core", map it to stdlib, the framework for this tree, or
narrow first-party under the absorb order above. Do not treat "core" as a
blank check for a parallel library.

## Procedure

1. List in-scope packages with locked version, tier, and direct parent when
   transitive.
2. For each package, gather usage in this tree (call sites, config keys,
   adapters). No usage and no required transitive role supports `remove`.
3. Check duplicate capability against sibling packages and against stdlib or
   framework surfaces for the same job.
4. Compare locked version to latest published safe version (Pass 2 / libyears).
   Lag alone does not force `upgrade` when a documented pin holds; name the
   pin reason under `keep` or clear it under `upgrade`.
5. Assign one primary disposition with evidence (paths, symbols, registry or
   recon sources). Label inference when coverage of an absorb candidate was
   not proven at call sites.
6. Rank work: security-affected and hot-path `upgrade` or `replace` first,
   then hot-path `absorb` or `remove`, then other tiers.
7. Do not apply lockfile or source edits in the sweep itself unless the person
   also asked to work the dispositions.

## Report contract

For each in-scope package, report labeled bullets:

- package and locked version, tier, parent when transitive;
- disposition (`keep`, `upgrade`, `remove`, `replace`, `absorb`,
  `fitness-reassess`);
- why (one concrete sentence);
- evidence kind (observed vs inference) and sources;
- next step (impact pass, resource compare, absorb spike, fitness
  reassessment, or none).

## Record and handoff

When the person asks to record the audit, or when collaboration-workflow
requires a durable trace for this work:

1. Write under `docs/issues/` while dispositions remain open work. Use
   `docs/reviews/` when the episode is a finished audit with no open
   implementation. Do not use `docs/dependencies/` unless an evidenced
   upstream defect appeared during the work.
2. Under Decisions, list each disposition as labeled bullets (package,
   disposition, why). Under Effects, list exact commands and observed
   results. Under Next, name the hardening episode when follow-on work is
   wanted: `hardening episode: engineering-audit then pressure-benchmarking
   on <paths or series>`; otherwise name the concrete next human step.
3. Participants, Next, and Source stay as their own headings per
   docs-conventions.

## Related

- `dependency-audit.md` - Pass 0 through Pass 3; this file is Pass 4;
- `selection-and-alteration.md` - prefer/reject and alteration checks when
  acting on a disposition;
- `upgrade-impact.md` - required before merge on `upgrade`, `replace`, or
  fitness-driven change;
- `minimal-implementation` - YAGNI for absorb into first-party and for custom
  replacement;
- pressure-benchmarking `hardening-episode.md` - after dispositions are
  recorded and the person asks to work them;
- collaboration-workflow - always-on pointer to that hardening episode.
