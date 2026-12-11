# CHANGELOG

## 1.4.0 (2026-12-11)

- Add an optional byte limit for JSON log lines, with a truncation marker on oversized records (RFC-0002)
- Configure a process-wide or per-logger limit, or cap complete lines written directly to an IO destination

## 1.3.3 (2026-11-10)

- Emit log lines with `JSON.generate` so boot and encode work under json 3, which removed `JSON.fast_generate`

## 1.3.2 (2026-11-07)

- Prefer `JSON.fast_generate` on generic `to_json_line`, structured-hash encoder assembly, and `LineEncoder` fast-path lines
- Keep hot-path optimizations always on: timestamp cache per UTC second, sanitizer and context fast paths, tag-list cache, single `Severity.name_for` per line
- Experimental: add `JsonLogging.isolation_level = :fiber` so context, tags, and hot-path caches isolate per Fiber (`:thread` remains default)
- Emit valid JSON when a large structured hash body is empty after field overrides
- Resolve the home-directory prefix without ActiveSupport `blank?`
- Stop release when confirmation input closes before an answer
- Require a matching `CHANGELOG.md` version heading before publish
- Run quality, test, and coverage jobs on pull requests to `main`

## 1.3.1 (2026-09-04)

- Copy large structured hashes before Rails parameter filtering so caller fields stay intact
- Keep original key names on the large-hash encoder path when a Rails parameter filter is present
- Isolate nested hashes in `with_context` from later caller mutations
- Match fallback sensitive-key detection to Rails default filter substrings including email, otp, ssn, token, and credentials
- Rebuild the compiled Rails parameter filter after in-place `filter_parameters` changes
- Treat JSON object and array strings longer than 10,000 characters as truncated text
- Replace home-directory prefixes in log strings and backtraces with a tilde
- Skip EventSubscriber writes when the logger has INFO disabled; keep the Rails event timestamp as an integer
- Keep overflow sensitive keys as filtered after the 50-key hash cap without copying their values
- Require json 2.21.2 or newer

## 1.3.0 (2026-07-25)

- BREAKING: Require Ruby 3.2+ and Rails 7+ (drop Ruby 2.7-3.1 and Rails 6 support)
- Add opt-in `JsonLogging::EventSubscriber` for Rails 8.1 `ActiveSupport::EventReporter` / `Rails.event` structured events

## 1.2.3 (2026-07-13)

- Reduce per-line work for plain string, hash, tagged, and context-scoped log messages on common shapes
- Sanitize flat and nested structured hash payloads without deep-copying the source when values are logging-safe primitives
- Reuse ISO8601 microsecond UTC timestamps when callers already supply them
- Skip context merging when tags and additional context are both empty
- Cache empty thread context as a frozen hash on the hot path
- Expand hot-path contract specs for fast-path logging and sanitization
- Encode large nested structured hash log lines in one pass with copy-on-write sanitization and JSON.generate instead of building a full sanitized tree first

## 1.2.2 (2026-07-08)

- Isolate log context per execution via `ActiveSupport::IsolatedExecutionState` when available
- Sanitize fallback formatter output when JSON encoding fails
- Refactor emit path into `LineEncoder`, `PayloadBuilder`, and `Severity` modules
- Cache sanitized `additional_context` per `with_context` scope on the hot path
- Memoize `ActiveSupport::ParameterFilter` when `filter_parameters` is unchanged
- Fast-path `sanitize_string` for clean ASCII text within length limits
- Sanitize tags at push time instead of on every log line
- Skip `deep_stringify_keys` when payload structure already uses string keys
- Add hot-path optimization specs

## 1.2.1 (2026-01-18)

- Refactor tag stack handling in JsonLogging formatter for improved maintainability
- Refactor timestamp handling in JsonLogging helpers to support Time.zone
- Add Ruby 4.0 support in gemspec and Appraisal configurations

## 1.2.0 (2025-11-07)

- Add support for service-specific tagged loggers: create loggers with permanent tags using `logger.tagged("service")` without a block
- Improve BroadcastLogger compatibility: service-specific loggers work with `ActiveSupport::BroadcastLogger`
- Fix LocalTagStorage implementation to match Rails' TaggedLogging behavior: use `tag_stack` attribute accessor pattern for proper tag isolation
- Add comprehensive examples in README for service-specific loggers and BroadcastLogger integration

## 1.1.0 (2025-11-04)

- Move tags to root level of JSON payload instead of nested in context (breaking change: tags now at `payload["tags"]` instead of `payload["context"]["tags"]`)
- Filter system-controlled keys (severity, timestamp, message, tags, context) from user context to prevent conflicts
- Prevent nested context objects when user context includes a `context` key
- Fix pending spec for TimeWithZone objects by requiring ActiveSupport time extensions

## 1.0.0 (2025-10-31)

- Initial stable release
