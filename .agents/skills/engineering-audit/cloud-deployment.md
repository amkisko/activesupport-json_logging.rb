# Cloud and deployment boundary

Run this companion when the tree declares or configures hosted compute, storage, network, identity, or orchestration. Skip when deployment is wholly outside the audit scope, and state that reason. Keep the finding contract in `security.md`.

Trace public ingress, workload identity, control-plane authority, east-west access, data stores, secrets, metadata services, and operator paths. Review the deployed-effective policy when available; a template alone may not describe reality.

Scan for: public exposure by default; wildcard identity or resource grants; one workload identity shared across trust zones; caller-controlled role or resource selection; metadata credential access; secret values in state or user data; management port exposure; network policy treated as identity; privileged runtime sockets; mutable images; drift that widens access; logs or snapshots with weaker policy than the primary store.

Use policy simulation, existing denial tests, or read-only effective-state inspection to check cross-role access, credential scope and lifetime, image digests, and drift.

## Storage, workload, and edge controls

- Object storage: distinguish the policy for listing a bucket or container from policy for reading and writing objects. Review inherited public grants, object access controls, and signed URLs for resource, operation, and expiry. Compare production policy with the declared access contract.
- Workload metadata: compare outbound request policy, including policy after redirects, with the workload's metadata access and identity configuration. Use source and effective policy for the check; do not contact the metadata service or retrieve a credential. The server-side request forgery boundary starts in `security.md`.
- Serverless: inventory public routes, queues, and other event sources. Check whether each trigger authenticates the appropriate sender and validates the event, whether the role is limited to the function's resources, whether state retained between requests leaks across principals, and whether layers are immutable. Prefer scoped workload identity to long-lived credentials in the environment.
- Edge: check that accepted hostnames and origin access policies agree across the CDN, gateway, and origin. A proxy routing rule does not grant application access.
- Managed model deployment: check who can invoke models, access each knowledge store, and run tools under the workload identity. `learned-systems.md` owns retrieval, memory, and action isolation.

## Skip

No hosted infrastructure or deployment configuration in scope: skip and say so.
