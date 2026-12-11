# Supply chain and release

Run this companion when the tree builds, downloads, generates, signs, packages, or releases executable artifacts. Skip when it does none of those, and state that reason. Keep the finding contract in `security.md`.

Trace source and dependency introduction through build, generated code, CI, artifact store, signing, publication, and installation. Name which identity can turn untrusted input into a trusted artifact.

Scan for: untrusted checkout with write credentials; event or branch text interpolated into a command; mutable third-party steps or downloads; build output accepted without provenance; signing material exposed to pull-request code; release approval that defaults off; generated artifacts not tied to reviewed source; package-name confusion; installer or update channel without authenticity and rollback rules.

Review the workflow's effective permissions, triggers, and artifact promotion path. Check that the workflow passes pull request titles, bodies, and branch names as data. A privileged trigger such as GitHub Actions `pull_request_target` must only execute trusted code. Check how third-party actions resolve to immutable commits, for example through full commit hashes or a verified workflow dependency lockfile. Check container image digests and confirm private namespaces resolve only through the intended registry.

Use configuration, digest or signature verification, clean-build comparisons, and existing release permission tests as evidence. A lockfile does not authenticate a registry or build worker.

Known advisories, package reachability, and freshness belong to `dependency-audit`. Link that assessment instead of duplicating it here.

## Skip

No build, download, generated artifact, package, or release path: skip and say so.
