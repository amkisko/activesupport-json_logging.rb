# Hardening episode

Use when the person asks to work dependency dispositions, or when an open
live-work note Next names a hardening episode after a dependency-audit
disposition sweep. This file owns the cross-skill sequence. Procedure detail
for each step stays in the named skill.

## Sequence

1. Resolve `these` from the open `docs/issues/` disposition list or Next line.
   Do not rebuild the list from chat memory alone when a durable note exists.
2. Apply dispositions through dependency-audit selection and alteration,
   upgrade impact, and upgrade resource compare when the resolved graph or
   runtime pin moves. Absorb means stdlib, framework, installed transitive, or
   narrow first-party under dependency-audit and `minimal-implementation`
   gates; custom code stays last.
3. Run engineering-audit read-only on the touched paths or hot path. Write
   ranked candidates into the same live-work note (or a linked issue). Do not
   modify the product during that audit run.
4. Run pressure-benchmarking: calibrate meter, baseline, stress, tighten, then
   at least ten optimize/prove cycles. Use the engineering-audit candidate
   list as optimize hypotheses. Name one primary series per cycle.
5. Iterative fixes follow working-rules: add or update a failing executable
   check, then fix. Inside the cooker, one hypothesis and one change per
   optimize cycle, then prove. Outside the cooker, treat fixes as a separate
   fix request after the audit.
6. When the primary series stays inside a third-party package after cooker
   rules and no high-confidence first-party candidate remains, record
   dependency fitness failure and return to dependency-audit upgrade impact
   fitness reassessment. Do not open a custom rewrite as an optimize cycle.
7. Stop under pressure-loop stop criteria, or when an explicit stop decision is
   recorded in the live-work note.

## Record routing

- open work, first-party findings, and pressure episode samples: `docs/issues/`
- finished audit with no open implementation: `docs/reviews/`
- evidenced upstream defects found during the work: `docs/dependencies/`
- accepted ceiling or shipped lock changes: `docs/changelogs/` when they ship

Do not store proactive graph audits under `docs/dependencies/`.

## Scope

Bound the episode to the disposition list and named paths or series. A full
tree engineering-audit plus a full cooker for every disposition is out of
scope unless the person asked for that breadth.

## Related

- dependency-audit `disposition-sweep.md` - Pass 4 and record handoff;
- engineering-audit - read-only candidates; separate fix request to mutate;
- `pressure-loop.md` - calibrate, cooker, report contract;
- collaboration-workflow - always-on pointer to this sequence;
- `minimal-implementation` - absorb and custom replacement gates.
