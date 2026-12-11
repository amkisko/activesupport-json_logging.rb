# HTTP, cache, and identity protocol

Run this companion when the audited tree speaks HTTP or an identity protocol. Skip when it does not, and state that reason. Keep the same finding fields and the kinds in `security.md`.

Ask whether framing, cache, and identity binding are separate controls.

Trace one lower-trust request through every proxy and identity hop to the protected action. Record which hop authenticates, which policy authorizes, which fields form the cache key, and which credential belongs to each hop.

## HTTP and cache

Scan for: response splitting or header injection; cache key that omits a credential, tenant, or entitlement mark; cacheable authenticated page; cache deception that stores a private response under a public URL; hop that strips or rewrites a security header without announcing it; shared CDN or static URLs that serve another principal's layout, bootstrap, or privileged chunk.

When a response carries entitlement-specific layouts or bootstraps, the cache key must include that entitlement dimension or the response must not be shared. Guessable privileged asset paths remain a capability-disclosure candidate even when the UI never links them. Entitlement-surface assessment lives in `security.md`.

## Identity protocol

Scan for: token accepted without audience or issuer bind; confused-deputy redirect; session fixation after a privilege change; recovery path that bypasses the second factor; API key in a query string or a referrer; mutual TLS claimed but not required on the sensitive hop.

A hop's own credential is never treated as the caller's. An invalid or expired credential gets a protocol-level failure status. A 200 response with an in-band error can cause a client to store an invalid token.

Use proxy configuration and existing tests to check consistent HTTP framing. Verify that shared caches keep anonymous and authenticated responses separate and preserve the tenant, entitlement, or individual identity boundaries required by each response.

## Account and session lifecycle

- Registration and linking: trace identifier normalization through uniqueness enforcement, verification, and account linking. Use the same identity rules for registration and recovery. Confirm that registration preserves existing accounts and restricts verification-only actions to verified users. Treat disposable-address restrictions as product policy. Bind OpenID Connect identities to the issuer and subject pair. Require separate proof of account ownership before linking accounts by email.
- Recovery and multifactor authentication: check that the server generates unpredictable, expiring, single-use codes and binds them to the account and purpose. Confirm that code consumption is atomic and that the server enforces attempt limits and the intended authentication strength on recovery and fallback paths. Build recovery links from a configured public origin, not request-supplied host headers.
- Sessions: check that the server rotates session identifiers at login and privilege changes, does not accept session identifiers in URLs, and sets cookie scope and flags for the application. Check the revocation policy for logout, password changes, and recovery, including old and concurrent sessions. Review cache behavior for private responses after logout.

## Federation and token verification

- OAuth and OpenID Connect: check exact registered redirect URI matching, with the port exception for native-app loopback IP redirects. Verify transaction binding and callback CSRF protection as specified for the flow. RFC 9700 requires PKCE for public clients using the authorization code grant and recommends PKCE for confidential clients. For PKCE, prefer `S256` to keep the verifier out of the authorization request. Check that the server consumes authorization codes once. When it issues refresh tokens to public clients, check sender constraint or rotation. Review discovery and verification-key URLs against trusted issuer configuration and outbound request policy.
- JSON Web Tokens: check each token profile's algorithm and key policy and required issuer, audience, and expiration checks. Verify that profiles sharing an issuer reject each other's tokens. Restrict key selection to trusted locations even when unverified headers name a key. Check that server-side logout and token lifetimes match the documented revocation contract.
- SAML: check that the node consumed for identity is the node covered by signature verification. Check trusted issuer, audience, destination, freshness, and response correlation according to the flow.

## WebAuthn and passkeys

Check server-generated challenges for unpredictability, expiry, transaction binding, and single use. For registration and authentication, check the operation type, relying party ID, origin, and user-presence and user-verification rules for the ceremony. On registration, check credential uniqueness and the attestation policy. On authentication, verify that the server checks the signature with the stored key for the credential and binds that credential to the account being authenticated. Use the signature counter as a risk signal when the authenticator supports it. Account recovery must preserve the product's authentication assurance.

Use source, configuration, and existing tests to check the rejection and revocation contracts. Report missing evidence separately from failed controls.

## References

- [OAuth 2.0 security best current practice](https://www.rfc-editor.org/rfc/rfc9700#section-2.1)
- [OAuth 2.0 native-app loopback redirects](https://www.rfc-editor.org/rfc/rfc8252#section-7.3)
- [OpenID Connect claim stability and uniqueness](https://openid.net/specs/openid-connect-core-1_0.html#ClaimStability)
- [JWT best current practices](https://www.rfc-editor.org/rfc/rfc8725#section-3)
- [Web Authentication relying party operations](https://www.w3.org/TR/webauthn-3/#sctn-rp-operations)

## Skip

No HTTP and no identity protocol: skip and say so.
