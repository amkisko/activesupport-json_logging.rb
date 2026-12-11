# Client surface

Run this companion when the audited tree has a browser, embedded browser, or other client that executes untrusted markup or script. Skip when it does not, and state that reason. Keep the same finding fields and the kinds in `security.md`.

Scan for: document-object mutation from untrusted HTML; `postMessage` without origin check; prototype pollution when a deep merge accepts keys from client data; UI redress that covers a trusted control; storage that a less-trusted origin can read; layouts, bootstraps, bundles, or source maps that disclose capabilities outside the principal's entitlements.

Trace untrusted markup, URL, message, storage value, and server response through parsing and rendering to script, navigation, credential, clipboard, download, or trusted-control sinks. Keep browser origin, application identity, and displayed identity distinct.

Validate with hostile origins, nested frames, encoded URLs, stale storage, navigation during an in-progress write, and content-security controls at the actual response. A client-side sanitizer or visual confirmation is not authorization for the server-side action.

Exact-asset delivery stays in `security.md` entitlement-surface assessment. On this surface, treat every script, style, chunk URL, bootstrap field, and production source map as part of what the principal received. A shared mega-bundle or a layout that lists inaccessible features as hidden or disabled is a candidate for capability disclosure. DOM absence alone does not close the class.

The distinction between unlabeled controls and explicitly decorative elements stays in `product-surface.md`. Extension privileges and the choice of local storage or platform credential store belong in `local-application.md`.

## Skip

No browser or embedded-browser surface: skip and say so.
