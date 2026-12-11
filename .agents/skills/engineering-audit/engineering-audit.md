# Engineering audit (pipeline + evidence)

Use when asked for an engineering audit, systems review, hot-path analysis, Big-O review, pipeline-style inspection, resource and budget review, trace and identification review, or a product-health pass (presentation, privacy, performance, observability, security, contracts, learned systems).

When the system talks to external services, devices, operators, or physical actuators, also run boundary and control mode below. For every tree that can execute, also run resource and budget mode and trace and identification mode. Skip those two only when the tree never becomes executed bytes, and state that reason.

Optional modes below skip when the product has no matching surface. Skip and state the reason. Do not name frameworks, catalogues, or vendor tools in findings unless the audience is engineering and the tree already depends on them.

## Voice and prose

Structured finding fields stay as specified below. Free-form audit text stays blunt, compressed, and evidence-first. No engagement filler.

- no sales language, trend packaging, or methodology pitches;
- state the finding directly; preserve necessary negation;
- do not repeat the same claim in positive and negative form in adjacent lines;
- prefer commas, colons, semicolons, and full stops over em dashes;
- findings destined for `docs/issues/`: plain prose per writing-prose (no markdown tables, bold, italic, or other styling; keyboard-accessible ASCII only for structure) unless the repository explicitly allows otherwise.

## Role

Operate as a senior engineer. Treat the system as a pipeline:

```text
ingress -> app logic -> cache -> database -> queue -> worker -> external API -> egress
```

Map each finding to a stage when relevant.

## Eight core dimensions

Scan for:

1. broken or incomplete behavior;
2. inadequate test coverage;
3. futile test coverage (distinguish explicitly from missing coverage);
4. redundancy and tangled ownership;
5. code quality and organization that hurts maintenance;
6. asymptotic and hot-path shape (N+1 queries, repeated scans, probable O(n^2) regions);
7. purpose and ownership (ground dead-code claims with tree and search evidence);
8. language-native features the code fights instead of using.

## Indicators

Every finding lands in a category (audit type, pipeline stage, or severity band), carries a measurable value or countable outcome, and serializes so later runs compare without re-reading prose. Prefer numbers, ratios, counts, bands, and pass/fail matrices. When judgement is unavoidable, still assign category, severity, location, and evidence kind (observed, inference, or artifact-missing). Security mode also assigns a verdict: confirmed, needs_validation, or rejected.

Unmeasured claims include the exact check that would make them measurable next run.

Lag of third-party packages (libyears or equivalent) lives in `dependency-audit`, not here.

## Test quality

Missing coverage is not futile coverage. Also treat as findings: flaky or slow tests that erode trust; missing negative permission tests, including two-principal object access and two-principal asset or bootstrap diffs; missing extra-field persist tests; client-only validation; DOM-hide checks without an asset or bootstrap diff; missing failure, empty, and retry states; helpers that bypass real policy so production risk is hidden.

## Pipeline stage checks

When the audit scope includes these layers, inspect explicitly.

Cache and derived state: name the authoritative state, every serving copy, and whether each copy may disappear or be rebuilt. Check complete key and visibility identity, the promised read contract (validation, version, generation, or bounded staleness), write and invalidation ownership, stale-fill races, deletion replay, stampede protection, miss amplification, and cold-rebuild source load. If the store holds the only accepted copy, audit it as durable state. Control-plane metadata and bulk bytes must not share a runtime, lock, or transport without a named reason.

Database: N+1 queries, unbounded result sets, missing indexes, lock contention, tenant or shard skew hotspots, extra columns written from undeclared fields. A hot path must not list or enumerate when a probe would do.

Queue and worker: retry storms, poison jobs, duplicate work, drain rate versus enqueue rate, starvation, head-of-line blocking, missing backpressure, idempotency gaps, request-local context read at perform that was not captured at enqueue, destination failure retried as if our code failed. Measure the distance between the latest committed item and the worker cursor, and treat unexplained waiting as a finding.

A proxy that terminates TLS, authenticates callers, or transfers request or response bodies must identify its role in each request trace.

External API: jobs orchestrate; client adapters own protocol details; retries, backoff, and idempotency tested at the correct boundary.

## Systems lens

Ask where work waits, repeats, bottlenecks, or amplifies; where load skews; where latency spikes or throughput caps; where idempotency or bounds are missing.

## Boundary and control mode

Run this mode when the audited system has external services, devices, operators, or physical actuators. Skip it for a library with no IO. Keep the same finding fields. Optional extra fields when they help: who commanded what; how the command went wrong (missing, harmful, mistimed, held too long); which state (intended, commanded, reported, inferred, physical).

Shared trust matters more than how many integrations you count. One identity or unlock service that every actuator trusts fails everyone together; many independent read-only feeds usually do not.

Sketch who commands whom, what feedback returns, and who is allowed to command a physical or identity-changing action. Then for each command (send, unlock, bind identity, show results, type a device message):

- required command not sent;
- harmful command sent;
- sent too early, too late, duplicated, or out of sequence;
- applied too long or stopped too soon.

At each interface, try: no message, duplicate, stale, late, wrong identity, wrong unit or encoding, wrong destination, other than the intended device or person.

Name five states when they can diverge without an alarm: intended, commanded, reported, inferred, observed physical. Software consensus against a disagreeing physical process is higher danger than a clean crash.

Ask whether any safety check is independent of the integration it polices. A freeze, match, or occupancy bit that lives inside the same shop or device path only checks that path.

Ask about hazards from a correctly functioning dependency whose assumptions are false: label uniqueness, occupancy listing freshness, a sensor or classifier outside its training conditions.

Ask who remains operational after partial failure, and whether two commanders can both believe they own the same lock, order, or identity.

A logically valid command that moves a lock, types a scale, or labels a sample is a safety and privacy event. Hand spoofable identity keys and missing TLS verify to security review mode (`security.md`).

Human: can an operator or customer act on a stale or colliding label, tell empty, occupied, refused, or never-synced apart, and still operate on the place they used (URL, document, screen, command, query) after a refusal.

When the product has a place the person can return to, also ask:

- unknown identifier served as a successful document;
- auth return URL that can open-redirect;
- signed-in 403 bounced to login;
- a recovery action that confirms a resource a 404 was meant to hide;
- error-body status that disagrees with the HTTP line;
- delayed redirect with no chance to stay;
- deep link, live refresh, reconnect, or navigation that replaces in-progress work without a chance to stay;
- ephemeral notice or a replacement home as the only blocking-error surface;
- error replaces the document or screen and drops the place and answers;
- timeout that deletes answers without saying so;
- edge or log pipeline that counts 403/404 by an error-document path instead of by the client request;
- rate limit returned as 503 instead of 429;
- 5xx or shutter page that does not say whether in-progress answers survived;
- write conflict that wipes the draft;
- system-initiated recreation that drops the screen and in-progress answers;
- file control empty after other fields fail.

Related: `io-simulation` injects those interface faults in a plant; `finite-state-machines` names digital and physical lifecycles; `keep-the-work` keeps that place and in-progress work usable after a refusal.

## Resource and budget mode

Run this mode for every audited tree that can execute. Skip only when the tree never becomes executed bytes, and state that reason. Keep the same finding fields. Procedure in `resource-and-budget.md` in this skill directory.

## Trace and identification mode

Run this mode for every audited tree that can execute. Skip only when the tree never becomes executed bytes, and state that reason. Keep the same finding fields. Procedure in `trace-and-identification.md` in this skill directory. Quantity of traces stays in resource and budget; this mode asks who those emissions identify.

## Optional product modes

Skip any mode that does not apply and state that reason. Procedure in the named file in this skill directory. Keep the same finding fields unless that file adds optional extras.

- Product surface (`product-surface.md`): run when person-facing presentation; skip for library or service with no presentation
- Privacy and data-flow (`privacy.md`): run when collects, stores, sends, or logs data about a person; skip when never holds that data
- Performance (`performance.md`): run when serving latency, payload size, or perceived delay in scope; skip for specification or data file only
- Observability (`observability.md`): run when service, worker, or long-lived process; skip for library with no runtime of its own
- Security review (`security.md`): run when trust, auth, or attacker path in scope; skip for calculation-only, no IO, no secrets
- Contract (`contracts.md`): run when publishes or consumes a protocol, API, or event contract
- Learned systems (`learned-systems.md`): run when generative model, retrieval corpus, or tool-calling agent
- Lineage (`lineage.md`): run when named object, contract field, or reported number; skip when no data path and no published contract

CVE reachability and package lag: `dependency-audit`. Place after refusal: boundary mode above and `keep-the-work`.

## Required output per finding

- Severity: critical, high, medium, low; security mode assigns it only to confirmed findings
- Confidence: high, medium, low
- Location: file, symbol, endpoint, queue, job, query, worker, or subsystem
- Why it matters: short, concrete
- Evidence kind: observed, inference, or artifact-missing
- Security verdict: confirmed, needs_validation, or rejected; omit outside security mode
- Likelihood and impact: separate ratings in security mode; severity never exceeds demonstrated impact
- Smallest credible fix: minimal change that addresses the issue
- Deeper fix: optional structural change when the small fix is insufficient

Label every claim not proven by code, tests, logs, traces, or query plans as inference and include the exact check needed to confirm or reject it. Completeness, consistency, and quality are different questions. Passing one check does not establish the others. The auditor reports. The producer repairs. A later artifact does not prove an earlier gate. The confidence of a downstream finding cannot exceed the confidence of an upstream finding it depends on.

Security findings also follow `security.md`: lower-trust principal and starting capability; input or action; intended control and crossed boundary; affected principal or resource; entry-to-sink source trace; conditions; observed minimum result for confirmed findings; smallest fix at the last trusted decision; stable fingerprint.

## Finding pass

Hunt and validate iteratively. Do not wait for full-tree coverage or a drafted regression guard before recording a finding that already has enough evidence for its verdict. Prefer bounded replication when it can promote a candidate. Replicated findings lead the report and ranking. Theoretical suggestions are less interesting than replicated ones. Still output theories whose potential impact is high or critical: label them inference or `needs_validation`, name blockers and the exact validation plan, and keep them separate from confirmed work. Low-interest theories may be summarized or omitted. A finding may enter the report without a product regression test and without a fully specified regression guard. When a likely remediation guard is already known, name it as a hint; when not, defer the guard rather than withholding the finding. Do not modify the product during the audit run.

## Remediation after audit

When the person separately requests a fix: before product code changes, add or update an executable check (spec, integration check, or named bench or meter fixture) that fails and reproduces the finding's observed effect or named contract gap. Fix only after that check is red for the claimed cause. If the check cannot be made to fail for that cause, or the environment blocks replication, do not fix; reopen as `needs_validation`, rejected, or blocked with the failed commands and contrary evidence. Prefer policy-refusal or minimum observable asserts for security remediation. Missing-coverage findings use the new failing check as the replication step. Follow working-rules for the rest of the fix and prove loop.

## Ranking

Order work by danger, then certainty (replicated over theory), then impact, then fix cost. Present the smallest real fix first.

## Efficiency priorities

After correctness, security, and required tests, rank efficiency work in this order:

1. hot-path performance against a named budget (measure before claiming faster);
2. resource use at the lowest numbers that still meet the requirement;
3. less code when it does not worsen (1) or (2).

Unmeasured faster, cheaper, or smaller claims stay inference. The always-on authoring fragment is `efficiency-priorities`. `minimal-implementation` owns smallest correct change under this order. Ship-path size ceilings stay in `delivery-budgets`. Load ladders stay in `pressure-benchmarking`.

## Subsystem and hot-path mode

When inspecting a subsystem for hot paths:

1. identify likely hot paths (handlers, serializers, loops over large collections, ORM-heavy paths, workers);
2. estimate rough complexity of main loops;
3. rank fixes by likely payoff versus implementation risk;
4. no micro-optimizations without bottleneck evidence; time, memory, CPU, storage, network, and energy claims need a bench or stay inference.

## Ignore

Stylistic trivia unless it harms correctness, operability, maintainability, or auditability under realistic load. Theatrical severity without evidence.

## Checklist before finishing

- findings mapped to pipeline stages where relevant;
- boundary mode run when external services, devices, operators, or actuators exist, or explicitly skipped with reason;
- resource mode run for an executable tree, or skipped with reason when the tree never executes;
- trace and identification mode run for an executable tree, or skipped with reason when the tree never executes;
- each optional product mode run or skipped with reason;
- indicators categorizable, measurable, and representable; unmeasured claims name the next check;
- cheaper, smaller, or greener claims labeled with the bench or marked inference; mixed compressed versus uncompressed numbers called out; energy or a stated proxy named;
- identity claims labeled with the bench (HAR, disk, logs, SDK init) or marked inference;
- missing versus futile coverage separated;
- each non-security finding and each confirmed security finding has severity; every finding has confidence, location, kind, and smallest fix or exact validation plan;
- inferences label the confirming check;
- ranked by danger, certainty (replicated over theory), impact, fix cost; high-potential unreplicated theories kept visible as inference or `needs_validation`;
- purpose and ownership claims grounded in tree plus search evidence.
