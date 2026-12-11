# RFC 0002: Max line bytes

- Type: Standards Track
- Status: Proposed
- Created: 2026-12-11
- Author: Andrei Makarov
- Feature Name: max-line-bytes

## Summary

Add an opt-in byte budget for each emitted JSON log line, applied after `JSON.generate`, so platform sinks that split or reject long lines receive valid JSON under a configured limit.

## Motivation

Field sanitization caps string length in characters. Multi-byte UTF-8 and multi-field payloads can still exceed platform line limits. Heroku documents a 10,000-byte limit for dyno-generated records. It emits longer lines as separate records, which can split a JSON object. A caller can set a lower byte limit before sending records.

## Guide-level explanation

Default stays off:

```ruby
JsonLogging.max_line_bytes # => nil
```

Enable for a Logplex-bound process:

```ruby
JsonLogging.max_line_bytes = 9_500
```

Or per logger:

```ruby
logger = JsonLogging.logger($stdout, max_line_bytes: 9_500)
```

Raw IO that bypasses the logger encode path can use:

```ruby
io = JsonLogging.line_capped($stdout, 9_500)
```

When a line is shrunk, the JSON object includes `"truncated": true`. Field sanitization (`MAX_STRING_LENGTH` and related caps) stays unchanged and separate.

## Reference-level explanation

### Setting

- The budget is an Integer of at least 18 bytes. The minimum fits the JSON object `{"truncated":true}`.
- Both `JsonLogging.logger(..., max_line_bytes:)` and `JsonLogging.new(logger, max_line_bytes:)` support a local value. Invalid limits raise `ArgumentError`.
- A logger without a local value inherits `JsonLogging.max_line_bytes`.
- A logger may set `max_line_bytes` to `nil` to disable capping for that logger even when the process default is set.

### Measurement

The budget counts UTF-8 bytes of the JSON object string without the trailing newline. The written line is still JSON plus `\n`.

### Algorithm

1. Encode the payload with `JSON.generate`.
2. If `max_line_bytes` is nil or `bytesize` is within budget, emit the line.
3. Otherwise work on a private copy, set root `"truncated"` to `true`, and shorten up to 64 of the longest non-protected string leaves until the encoded JSON fits.
4. Protected top-level keys are not shortened: `severity`, `timestamp`, `name`, `truncated`.
5. String shortening accounts for JSON escapes, preserves complete UTF-8 characters, and appends `...[truncated]` when the suffix fits.
6. If the payload still exceeds the budget, emit a fallback with `"truncated": true`. Keep the protected metadata when it fits, shortening or omitting the fallback message as needed.

### Scope

The logger and its formatter apply the resolved budget. An `EventSubscriber` uses that same setting when its destination is a directly wrapped logger. A standalone formatter or a subscriber with an IO, plain logger, or broadcast logger uses the process default.

`JsonLogging.line_capped(io, max_line_bytes)` applies a local cap to each complete line supplied to `write` or `<<`. An oversized JSON value that has no object fields or exceeds the parser depth limit produces the truncation marker. An oversized line that cannot be parsed as JSON is shortened as plain text with UTF-8-safe byte truncation.

### Non-goals

- Changing character-based field sanitization defaults.
- Enabling a 9_500 byte default for all sinks.
- Truncating opaque non-JSON bytes into fake JSON on the Device wrapper; non-JSON writes that exceed the budget are UTF-8-safe byte-truncated and are not claimed to be JSON.

## Drawbacks

Over-budget lines pay parse or re-encode cost. Aggressive budgets discard payload detail. A shared process default is wrong for mixed sinks unless per-logger overrides are used.

## Rationale and alternatives

Encode-after is required because JSON escaping changes byte length. A Device-only fix misses nothing if encode already caps, but encode-after covers EventSubscriber and fast paths without relying on formatter hooks. Pre-encode character guesses are insufficient for UTF-8 and escaping.

## Prior art

[Heroku log line limits](https://devcenter.heroku.com/articles/limits#line-length).

## Unresolved questions

None for Proposed. Per-destination budgets under a single BroadcastLogger encode remain an operator concern via separate wrapped loggers.

## Future possibilities

Metrics for how often the budget fires. Optional allowlists of shrinkable keys.
