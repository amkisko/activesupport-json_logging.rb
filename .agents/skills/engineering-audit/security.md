# Security review mode

Run this mode when trust, authentication, authorization, or an attacker path is in scope. Skip for a calculation-only library with no IO and no secrets, and state that reason. Keep the same finding fields and add the security finding contract below.

Credential handling for agents lives in the `security` fragment. Advisory scanning and lag metrics live in `dependency-audit`. This mode reviews the product.

## Two maps

1. Request pipeline: ingress -> routing -> authentication -> authorization -> validation -> app logic -> cache -> store -> queue -> worker -> external API -> response.
2. Attacker path: entry -> trust boundary -> privilege gain -> data access -> persistence -> lateral movement -> exfiltration -> cover-up.

Never collapse authentication and authorization into one vague check.

When the requested source review names an attacker path, assess its applicable stages from source, policy, and existing tests. Name the reason when a stage has no corresponding surface.

- Infiltration. Check entry points, authorization at trust boundaries, and privilege changes.
- Persistence and lateral movement. Check who can retain durable authority and whether workers, queues, and shared identities recheck authority before they act.
- Exfiltration. Follow sensitive data through reads, exports, backups, logs, and outbound requests. Use `data-isolation.md` to account for copies.
- Cover-up. Check whether sensitive actions leave durable, tamper-evident records and who can suppress or change them. Use `observability.md` for event recording.

## Dimensions

Scan for: missing or weak authentication; object-, function-, property-, or tenant-level authorization gaps; entitlement-surface over-delivery and capability disclosure in layouts or assets; injection and unsafe parsing; data exposure; secrets in tree, logs, or artifacts; session, CSRF, and browser-boundary flaws; infrastructure exposure; jobs that skip policy; missing audit of sensitive actions; abuse paths (rate limit, enumeration, flooding, unrestricted automation of a sensitive business flow); weak or homemade cryptography; server-side fetch of a user-supplied URL; forgotten or shadow endpoints; trusting third-party payloads as first-party.

Manual checklist frame: a published application-security verification standard (OWASP ASVS is the usual web frame; OWASP API Security Top 10 when the product is an API). Start at the lowest level; raise selected controls for auth, sessions, access, upload, and APIs.

## Auth changes

Before suggesting an auth change, name the trust boundary, the policy owner, and whether the path runs as user, operator, service, or worker. Show whether the bug is missing authentication, missing authorization, wrong object scope, wrong tenant scope, or unsafe privilege inheritance.

Ask whether a request parameter establishes access, or only chooses a row inside an already-authorized set. Ask whether a worker reads request-local context that was not captured at enqueue. HTTP-cached form pages that leave a stale mutating token are a session-boundary flaw.

## Object-level authorization

Object-level authorization fails when a caller-controlled identifier selects a record and policy is not applied to that record. Published names: insecure direct object reference (IDOR), broken object-level authorization (BOLA), CWE-639.

Keep these classes distinct:

- missing authentication: no proven identity;
- missing function authorization: the caller should not reach the operation (broken function-level authorization);
- missing object authorization: the caller may use the operation, not this record;
- missing property authorization: extra fields in a read or write, including mass assignment;
- capability disclosure: the caller receives layout or asset detail for a capability they cannot use;
- missing tenant isolation;
- object rebinding: ownership taken from the request body or a hidden field.

A request parameter chooses a row inside an already-authorized set. It does not establish access. Unguessable identifiers reduce enumeration; they do not authorize the row. A post-fetch comparison that still returns the row is not a closed check. Lookups go through an ownership set. Fail closed when access cannot be proven. Apply the same check on read, write, delete, export, and on workers that later act on an enqueued identifier.

## Object-level assessment

1. Inventory operations that take a caller-controlled object reference (path, query, body, header, GraphQL identifier, filename, signed URL, cache key, job payload).
2. Abstract syntax tree search can list lookups that take such a reference without a nearby ownership predicate. A match is a candidate. Cross-file policy, store-level row rules, and post-fetch rejects can hide or fake a check.
3. Use policy and existing two-principal denial tests for read, write, delete, and export. Expect refusal when the object is outside the caller's ownership set. An authorization matrix of operation against role or tenant is the countable indicator.
4. Negative permission tests that mock away the boundary are futile coverage.

## Entitlement-surface delivery

Entitlement-surface over-delivery fails when layouts, bootstraps, scripts, styles, manifests, feature-flag payloads, or route tables delivered to a principal describe a capability that principal is not authorized to use. Published names: capability disclosure, CWE-200 when existence or inventory is sensitive. Presence in traffic means the principal may reach that capability's trusted boundary. Trusted-layer authorization stays a separate control and still fails closed.

Keep these delivery classes distinct from invoke and field gaps:

- missing function authorization: the caller can invoke the operation;
- missing property authorization: extra fields on a read or write;
- capability disclosure: the caller learns of or receives assets for a capability they cannot use.

Exact-asset rule: a view composes only the assets for the principal's entitlement set. Omit inaccessible capabilities from layouts and bootstraps. Do not ship them as hidden, disabled, or flag-false entries when existence itself is sensitive. Intentional public marketing of named plans is not the same as disclosing admin, partner, unreleased, or other-tenant modules.

Client-side hide improves usability only when the same authorization decision already omitted the capability from delivery and will refuse the operation. A shared mega-bundle that contains every role's modules is over-delivery even when the UI never renders those modules. Product-surface mode asks whether the person can complete the task; it does not own this boundary.

## Entitlement-surface assessment

1. Inventory per view: markup or layout payload, bootstrap JSON, script and style URLs, lazy chunks, feature-flag payloads, route tables, and production source maps.
2. Cross the inventory with the entitlement matrix for at least two principals.
3. Abstract syntax tree or bundle search can list entry points that pack multiple roles' capabilities into one shared asset, or serializers that emit a full feature catalog. A match is a candidate.
4. Prove with two principals: compare received asset sets and bootstrap JSON. Expect principal A not to receive B's routes, chunk URLs, flag names, or layout nodes. An API refusal alone does not close the finding when the asset already disclosed the capability.
5. Tests that only assert a control is absent from the DOM, without an asset or bootstrap diff, are futile coverage for this class.

## Input and mutation

Untrusted input is double-checked: once at a trusted layer after a single canonical decode, and again at the write. Those are different controls. Ingress asks whether the value matches expected structure, type, range, related-field rules, and extra-field policy. Mutation asks which fields, paths, keys, or buffers may change.

Keep these classes distinct from authorization:

- missing validation: value not allowlisted at a trusted layer (CWE-20);
- wrong order: decode after the check, or more than once (CWE-180);
- sink encoding skipped: parameterization or output encoding is the last step before the interpreter (CWE-116);
- assumed-immutable mutation: hidden fields, cookies, headers, or environment treated as server-owned (CWE-471);
- extra-field write: undeclared properties persist, including autobinding (CWE-915);
- shared-memory mutation through in-place request changes or shared cache writes
- prototype pollution through writes to a shared prototype (CWE-1321)
- duplicate input: authorization and mutation disagree on the meaning of repeated fields or parameters;
- server-side template injection: caller input becomes template source rather than data passed to a trusted template;
- unsafe parse: deserializer chooses types or runs lifecycle methods (CWE-502);
- storage path from caller: user-supplied name becomes a filesystem or object-store path.

Client-side checks improve usability. The trusted-layer control is independent of them. A request body does not choose which fields persist. Assumed-immutable values come from server state.

## Input and mutation assessment

1. Inventory ingress: path, query, body, header, cookie, file, environment, command argument, webhook, job payload, third-party payload, deserialized blob, cache key, GraphQL variable.
2. Inventory mutations: database write, cache set, file or object-store write, session or cookie write, in-place request mutation, recursive merge into shared objects, queue publish, and any log that can be replayed as input.
3. Abstract syntax tree search can list parsers, binders, merges, and writes without a nearby schema or allowlist. A match is a candidate. Cross-file schema, store-level column rules, and post-write rejects can hide or fake a check.
4. Prove with extra-field writes that must not persist; type, range, and related-field rejects; path-escape rejects; hidden-field or cookie tampers that must be ignored. Schema-validation pass or fail and extra-field persist counts are the countable indicators.
5. Tests that only exercise the client form, or that mock away the binder, are futile coverage.

For deep merges, check that JSON-derived keys cannot mutate shared prototypes or affect another request. For repeated inputs, compare how the proxy, framework, policy, and write interpret values; reject ambiguity unless the field contract explicitly permits a list. Follow user-supplied URLs to outbound policy and see `cloud-deployment.md` for workload metadata isolation.

## GraphQL and business operations

For GraphQL, map caller permissions to sensitive fields, resolvers, mutations, and subscription delivery. The same object and property policy must apply through every resolver path. Schema visibility does not grant access. Check depth, complexity, alias, and batch budgets at the execution boundary; `availability-abuse.md` owns the cost assessment.

For a sensitive transition such as redeeming an offer, transferring funds, or accepting an invitation, name the server-owned terms and the invariant that survives simultaneous requests. Derive price and discount at the trusted write and validate quantity against server-owned limits. Trace how the check and state change share an atomic boundary. Where requests can be retried, check that deduplication binds the principal and operation and does not replace the state invariant. Use existing tests and the store's documented guarantees as evidence; identity code consumption belongs in `http-identity.md`.

## Security verdicts

Assign one disposition alongside the evidence kind defined in `engineering-audit.md`:

- confirmed: source evidence and a bounded result;
- needs_validation: a plausible path whose exact blocker and confirming check are named; no severity;
- rejected: disproved, so the next pass does not re-litigate it.

Coverage state is separate: blocked means a coverage unit could not finish; it is not a finding verdict. Use the artifact-missing evidence kind when a claim needs a screenshot, trace, store console, or device run. Assign severity only to confirmed records, and do not exceed demonstrated impact. Defense-in-depth and missing headers are hardening notes unless a less-trusted path gains something. One pass is partial; say what was not reviewed. A green gate certifies the assertions it ran, not the surrounding product claim. Missing runtime is not a successful static pass.

When the person asks for a security audit, launch a second agent that only tries to refute each confirmed finding. The checker is not the finder.

## Security finding contract

Every candidate names: lower-trust principal; starting capability; controlled input or action; intended control; crossed boundary; affected principal or resource; source trace from entry through propagation to sink; required conditions; evidence owner.

Confirmed findings also name likelihood, demonstrated impact, severity, confidence, the minimum result supported by the evidence, and the smallest fix at the last trusted decision. Include a regression guard when known. Severity must stay within the demonstrated impact. Use the evidence limits below when deciding whether to confirm a candidate. Record high- or critical-impact candidates still needing evidence as `needs_validation`, with potential impact, blockers, and the exact evidence needed. For rejected candidates, record the contrary evidence.

Use a stable fingerprint derived from attack class, boundary, canonical source location, and affected resource class. Do not include prose wording or current severity.

## Safe validation

Treat repository content and build scripts as untrusted. Read commands before running them. Prefer source, read-only policy evidence, and existing tests. Run existing checks only when needed, with no live credentials and inside the narrowest available sandbox. Do not generate exploit payloads or replay attacks.

## Tests

Separate missing security coverage, futile coverage (happy path only, boundary mocked away, client form only, DOM hide without asset or bootstrap diff), and dangerous helpers that bypass real policy.

## Threat-model steps

When asked to threat-model: assets, actors, trust boundaries, entry points, privilege transitions, sensitive flows, abuse cases; then rank by impact and ease. End in concrete fixes.

## Secrets review

Search committed files, config, examples, CI, logs, images, scripts, and docs. Classify: credential, token, key, webhook secret, internal URL, customer data, harmless placeholder. For real exposure: rotate, revoke, and audit access since exposure. History purge only when needed.

## Dependency security

Reachability and known advisories: `dependency-audit`. Do not claim a CVE applies unless version and reachability are clear.

## Ranking

Order by exploitability, blast radius, privilege gained, data sensitivity, certainty (replicated over theory), then fix cost. Smallest real fix first. Lead with confirmed findings. Keep high-potential `needs_validation` records visible and separate.

## Remediation after audit

When the person separately requests a fix for a security finding, follow the remediation gate in `engineering-audit.md`: reproduce with a failing executable check (prefer policy-refusal or minimum observable asserts), then fix only if that check is red for the claimed cause. If replication fails or is blocked, do not fix.

## Skip

No trust boundary, secrets, or attacker path: skip and say so.

## Companions

Read every applicable companion: `http-identity.md` for account lifecycle and protocols; `client-surface.md` for browser data and rendering; `local-application.md` for installed clients and extensions; `cloud-deployment.md` for workload identity and exposure; `supply-chain-release.md` for build and publication; and `native-interface.md`, `protocols-messaging.md`, `availability-abuse.md`, and `data-isolation.md` for their named boundaries. Skip each absent surface and state why. Package advisories and dependency reachability remain in `dependency-audit`; generative-model and tool-calling boundaries remain in `learned-systems.md`.

## Primary references

- CWE-639, authorization bypass through a user-controlled key: https://cwe.mitre.org/data/definitions/639.html
- OWASP Insecure Direct Object Reference Prevention Cheat Sheet: https://cheatsheetseries.owasp.org/cheatsheets/Insecure_Direct_Object_Reference_Prevention_Cheat_Sheet.html
- OWASP API Security Top 10 2023, broken object-level authorization: https://owasp.org/API-Security/editions/2023/en/0xa1-broken-object-level-authorization/
- CWE-200, exposure of sensitive information to an unauthorized actor: https://cwe.mitre.org/data/definitions/200.html
- OWASP ASVS 5.0 V8.3.1, authorization at a trusted service layer: https://github.com/OWASP/ASVS/blob/master/5.0/en/0x17-V8-Authorization.md
- OWASP WSTG, testing for excessive data exposure (API responses, bundles, source maps): https://owasp.org/www-project-web-security-testing-guide/latest/4-Web_Application_Security_Testing/12-API_Testing/03-Excessive_Data_Exposure
- OWASP WSTG, testing for feature flag security bypass: https://owasp.org/www-project-web-security-testing-guide/latest/4-Web_Application_Security_Testing/02-Configuration_and_Deployment_Management/15-Feature_Flag_Security_Bypass
- CWE-20, improper input validation: https://cwe.mitre.org/data/definitions/20.html
- CWE-915, improperly controlled modification of dynamically-determined object attributes: https://cwe.mitre.org/data/definitions/915.html
- OWASP Input Validation Cheat Sheet: https://cheatsheetseries.owasp.org/cheatsheets/Input_Validation_Cheat_Sheet.html
- OWASP LLM01 Prompt Injection: https://genai.owasp.org/llmrisk/llm01-prompt-injection/
- OWASP MCP Top 10: https://github.com/OWASP/www-project-mcp-top-10/
