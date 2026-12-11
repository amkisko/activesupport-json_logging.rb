# Reject Unreleased on release

## Participants

- Andrei Makarov (@amkisko)

## Decisions

`make release` / `usr/bin/release.rb` must refuse to publish while `CHANGELOG.md` still has notes under `## Unreleased`. Prepare the release first: move those bullets under `## X.Y.Z (YYYY-MM-DD)` and bump `JsonLogging::VERSION`, then run release.

## Effects

- `ReleaseVersionCheck.reject_unreleased_items!` aborts when the Unreleased section body is non-empty.
- Release runs that check before install and tests so a stale Unreleased section fails fast.
- README documents prepare-then-publish.

## Next

Cut the next gem version only after Unreleased notes move under a dated version heading.

## Source

- `usr/lib/release_version_check.rb`
- `usr/bin/release.rb`
- `spec/release_version_check_spec.rb`
