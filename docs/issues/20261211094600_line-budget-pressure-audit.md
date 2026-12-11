# Diff audit and line budget pressure measurements

## Decisions

- Scope: working changes against 29c8d75 (1.3.3), captured separately before repairs. Inputs run through sanitization, JSON encoding, byte limiting, and the configured destination. The release-note path runs from CHANGELOG.md to the file passed to the GitHub CLI. The provisioned guidance and Prayfile lock supplied process context.
- Rank output integrity first. Budgets below 18 bytes cannot hold the truncation marker. Direct formatting and Rails event output skipped local limits. Large arrays and deeply nested JSON broke the raw wrapper. JSON 3.1 rejected duplicate names in the structured encoder output, causing it to be cut as plain text.
- Rank metadata retention and release-note integrity next. Fallbacks dropped metadata that fit without a message. The release helper removed meaningful indentation and treated tab-separated headings differently between version lookup and note extraction.
- Rank CPU after correctness. The widest shape repeatedly traversed and encoded a full tree. The numeric fallback repeatedly searched for an eligible string after exhausting the only candidate. Escaped text lost its prefix because the encoded overflow was treated as a raw string length.
- Accept the output fixes and the measured CPU reductions. Keep the 9,500-byte measurement cap. Use a minimum configuration of 18 bytes and retain encoded string prefixes and fallback metadata where they fit.
- The buffer owner is the application before encoding and the configured sink after emission. The cap adds a truncation flag and consumes caller-provided fields after the normal sanitizer. The wrapper receives whatever the caller writes. It leaves filtering to the writer. Tests and measurements use synthetic strings and identifiers. File retention, remote delivery, and access policies belong to the sink.
- The affected consumer surfaces are the public Ruby API, server logs, and the release CLI. The tree has no product screen, database, worker, remote benchmark sink, or model pipeline. The audited runtime issues were reproduced with local IO.

## Effects

Initial direct suite: 304 examples, 0 failures, 3 optional profiles pending. Adding the first focused regressions produced 10 failures in 19 examples. Separate checks reproduced the file-creation side effect, deep JSON breakage, and the JSON 3.1 failure before their fixes.

After fixes and the concurrent Unreleased release guard, the direct suite had 322 examples, 0 failures, 3 optional profiles pending. Running the guard against this worktree exited 1 because Unreleased still contains notes. The Polyrun suite, RuboCop, and RBS validation passed through make test. Ruby 4.0.10 with JSON 3.1.0 passed 76 focused examples on ActiveSupport 8.1.4.1 and 62 on 7.2.3.2, with one Rails event reporter example pending on 7.2. Both local gem builds succeeded. The working package included the new runtime files. Publication requires a separate release run.

The legacy smoke benchmark showed five pressure target failures and reported zero RSS on this host. The dedicated probe below measured process peak RSS and supplied the comparison. The locked appraisal runs encountered an interpreter mismatch for an installed native extension and missing local gems on the matching Ruby patch. The focused JSON 3.1 runs used installed gems selected explicitly.

### Iterations at 1,200 records

Regression checks verified the minimum budget, direct formatter and event overrides, non-object JSON, retained fallback metadata, parser depth, validation before opening a file, and JSON 3.1 duplicate-name precedence. The release-note check verified indentation and heading boundaries. Performance cycles used a single primary series each.

1. c06, plain CPU. Byte slicing replaced per-character copying and fixed binary UTF-8 prefixes. CPU fell and peak RSS rose.
2. c07, fallback CPU. Stop looking for empty string leaves. CPU fell.
3. c08, escaped output length. Use escaped sizes to keep an input prefix. The emitted line rose from 63 to 9,499 bytes under the cap, with a CPU and RSS cost.
4. c09, wide CPU. Track encoded string-size deltas to avoid repeated whole-object encodes. CPU fell and encode p95 regressed in this intermediate result.
5. c10, wide CPU. Collect string locations once. CPU and p95 fell.
6. c11, fallback CPU. Compute the bounded fallback message in one step. The small CPU change was within run variation. Kept the bounded calculation and human-readable text.
7. c12, default CPU. Bypass the budget helpers when disabled. Checked at 1,200 and 30,000 records. The gain was below the observed variation. Reverted the bypass.
8. c15, plain peak RSS. Classify the first JSON token with a regular expression. The small RSS change came with a CPU regression. Replaced the expression.
9. c16, escaped CPU. Cut the encoded prefix at a UTF-8 and escape boundary. CPU fell while the emitted length stayed at 9,499 bytes.
10. c17, plain peak RSS. Reuse the input buffer through the length check and parser. RSS fell from the intermediate variant.
11. c18, plain CPU. Check leading bytes without copying the input to change its encoding. CPU fell.
12. c19, plain peak RSS. Try in-place UTF-8 scrubbing. RSS and CPU increased. Reverted the candidate.

### Measurement setup

- 2026-12-11, 09:33 to 09:46 EET. Darwin arm64, MRI Ruby 4.0.2, JSON 2.21.2. Benchmark process memory includes boot, fixtures, and the full process lifetime. CPU time is the energy proxy. Network is out of scope.
- Fixture axis: 200 baseline and 1,200 pressure records per fresh process after 100 warmup records. The disabled-path sensitivity run used 30,000 records. Each comparison alternated revision order. Three to five samples per variant are recorded below.
- Probe: `env -u BUNDLE_PATH ruby -rfiddle -rbundler/setup -Ilib benchmarks/line_budget.rb wide 1200`. Scenario names in the raw rows can replace `wide`. For another revision replace `-Ilib` with that snapshot's library directory. The sink counts emitted bytes and discards content.
- Calibration: `env -u BUNDLE_PATH ruby -rfiddle -rbundler/setup benchmarks/line_budget.rb --self-test`. Distinct p95 values were 19 and 39 microseconds. The touched 32 MiB buffer raised process peak RSS by about 32 MiB. The direct wide probe reported stage p95 separately from aggregate wall and CPU time.
- Gate: the maximum JSON content is 9,500 bytes. CPU comparison ceilings use 85% of the initial pressure median for wide, fallback, and plain, 85% of the first contract-correct variant for escaped, and 115% of the concurrent HEAD median for the disabled cases. The RSS check used 115% of the initial pressure median for each capped case.
- Verification commands: `env -u BUNDLE_PATH bundle exec rspec --format progress`, `env -u BUNDLE_PATH RUBOCOP_CACHE_ROOT=tmp/rubocop-cache make test`, `ruby -c usr/bin/release.rb`, `ruby -c usr/lib/release_version_check.rb`, and `git diff --check`. Focused JSON 3.1 commands selected the installed ActiveSupport, JSON, and Polyrun versions before invoking RSpec. Local gem size came from `gem build activesupport-json_logging.gemspec --output tmp/line-budget-audit/verified.gem` and `wc -c tmp/line-budget-audit/{head,verified}.gem`.

Focused JSON 3.1 commands and release preflight reproduction:

```sh
env -u BUNDLE_PATH RBENV_VERSION=4.0.10 ruby -e 'gem "activesupport", "8.1.4.1"; gem "json", "3.1.0"; gem "polyrun", "2.2.9"; require "rspec/core"; exit RSpec::Core::Runner.run(ARGV)' -- spec/json_logging_line_budget_spec.rb spec/json_logging_line_budget_edges_spec.rb spec/json_logging_event_subscriber_spec.rb spec/json_logging_optimizations_spec.rb --format progress
env -u BUNDLE_PATH RBENV_VERSION=4.0.10 ruby -e 'gem "activesupport", "7.2.3.2"; gem "json", "3.1.0"; gem "polyrun", "2.2.9"; require "active_support/parameter_filter"; require "rspec/core"; exit RSpec::Core::Runner.run(ARGV)' -- spec/json_logging_line_budget_spec.rb spec/json_logging_line_budget_edges_spec.rb spec/json_logging_optimizations_spec.rb --format progress
ruby -r ./usr/lib/release_version_check -e 'ReleaseVersionCheck.reject_unreleased_items!'
```

## Next

CHANGELOG and VERSION are prepared for 1.4.0; publish remains a separate `make release` after commit. The measured byte and CPU targets passed. The escaped, numeric fallback, and plain-text cases exceeded the original RSS comparison ceilings. Keep the process memory measurements open and leave the permanent resource ceilings unset. A local sink measured emitted bytes only.

## Source

- rfcs/0002-max-line-bytes.md
- benchmarks/line_budget.rb
- spec/json_logging_line_budget_edges_spec.rb
- spec/release_version_check_spec.rb
- https://devcenter.heroku.com/articles/limits#line-length

## Raw samples

Each row contains one vector per sample. Fields: CPU ms, wall ms, encode p95 us, write p95 us, process peak RSS bytes, emitted bytes, largest record bytes.

```text
baseline simple head  0.58,0.58,3.0,0.0,31145984,18000,89 0.55,0.55,3.0,1.0,30851072,18000,89 0.86,0.87,8.0,1.0,31113216,18000,89
baseline simple initial  0.6,0.6,3.0,1.0,31047680,18000,89 0.63,0.62,4.0,1.0,31064064,18000,89 0.68,0.67,4.0,1.0,31080448,18000,89
baseline structured head  19.8,19.83,149.0,1.0,32948224,652600,3262 18.52,18.56,130.0,1.0,32866304,652600,3262 18.23,18.24,128.0,1.0,32718848,652600,3262
baseline structured initial  18.2,18.22,129.0,1.0,32997376,652600,3262 18.61,18.63,133.0,1.0,33095680,652600,3262 18.6,18.61,125.0,1.0,32669696,652600,3262
baseline wide initial  225.01,225.49,1465.0,1.0,37715968,1900200,9500 219.89,220.06,1291.0,1.0,36978688,1900200,9500 210.25,210.61,1240.0,1.0,37535744,1900200,9500
baseline escaped initial  38.85,38.98,230.0,1.0,50970624,12800,63 39.48,39.51,218.0,1.0,50626560,12800,63 40.98,41.02,224.0,1.0,51068928,12800,63
baseline fallback initial  2741.73,2750.92,14572.0,1.0,37191680,16400,81 2703.87,2712.57,14293.0,1.0,37584896,16400,81 2655.68,2658.39,13909.0,1.0,37175296,16400,81
baseline plain initial  68.21,68.35,472.0,1.0,32079872,1900200,9500 70.28,70.5,488.0,1.0,32522240,1900200,9500 67.19,67.24,467.0,1.0,32522240,1900200,9500
stress simple head  3.7,3.69,3.0,1.0,31080448,108000,89 3.92,3.92,6.0,1.0,31440896,108000,89 3.73,3.75,3.0,1.0,31129600,108000,89 4.02,4.02,5.0,1.0,31162368,108000,89 3.82,3.81,4.0,1.0,31293440,108000,89
stress simple initial  3.8,3.8,4.0,1.0,31440896,108000,89 3.93,3.93,4.0,1.0,31129600,108000,89 4.4,4.7,4.0,1.0,30949376,108000,89 3.81,3.81,3.0,1.0,31358976,108000,89 4.16,4.21,4.0,1.0,31391744,108000,89
stress structured head  113.65,113.74,139.0,1.0,32800768,3915600,3262 111.83,111.93,135.0,1.0,32899072,3915600,3262 111.73,111.95,145.0,1.0,33095680,3915600,3262 118.65,120.85,154.0,1.0,32964608,3915600,3262 114.45,114.72,147.0,1.0,33144832,3915600,3262
stress structured initial  113.39,113.47,139.0,1.0,32980992,3915600,3262 115.47,116.23,158.0,1.0,32964608,3915600,3262 111.6,112.02,138.0,1.0,33030144,3915600,3262 114.28,114.53,140.0,1.0,32931840,3915600,3262 123.05,127.52,236.0,1.0,32833536,3915600,3262
stress wide initial  1272.64,1273.93,1242.0,1.0,37634048,11401200,9500 1340.32,1362.09,1387.0,1.0,37388288,11401200,9500 1304.59,1309.18,1273.0,1.0,37945344,11401200,9500 1344.42,1346.55,1385.0,1.0,37535744,11401200,9500 1347.55,1352.28,1398.0,1.0,37699584,11401200,9500
stress escaped initial  248.81,249.15,237.0,1.0,104038400,76800,63 250.05,250.63,242.0,1.0,104218624,76800,63 247.15,247.8,233.0,1.0,104448000,76800,63 244.88,245.21,231.0,1.0,104693760,76800,63 249.18,251.26,272.0,1.0,104611840,76800,63
stress fallback initial  16569.02,16953.91,14527.0,1.0,37634048,98400,81 16558.94,16607.39,14400.0,1.0,37765120,98400,81 16502.91,16589.85,14358.0,1.0,37519360,98400,81 16560.09,16677.74,14488.0,1.0,37715968,98400,81 16448.38,16562.38,14478.0,1.0,37437440,98400,81
stress plain initial  422.94,428.51,493.0,1.0,32768000,11401200,9500 404.47,405.57,459.0,1.0,32555008,11401200,9500 410.07,410.99,474.0,1.0,32505856,11401200,9500 438.31,448.54,572.0,1.0,32964608,11401200,9500 426.94,432.87,504.0,1.0,33013760,11401200,9500
c06-plain plain c05  421.84,422.69,495.0,1.0,32751616,11401200,9500 415.8,416.74,481.0,1.0,32702464,11401200,9500 422.53,423.99,508.0,1.0,32784384,11401200,9500
c06-plain plain c06  17.7,17.71,16.0,1.0,98091008,11401200,9500 18.84,18.87,19.0,1.0,96600064,11401200,9500 17.82,17.83,19.0,1.0,96567296,11401200,9500
c07-fallback fallback c06  16558.34,16603.32,14412.0,1.0,37928960,98400,81 16363.59,16427.57,14227.0,1.0,37879808,98400,81 16392.97,16441.04,14355.0,1.0,37535744,98400,81
c07-fallback fallback c07  1592.14,1595.5,1747.0,1.0,35241984,98400,81 1610.95,1616.01,1700.0,1.0,33308672,98400,81 1603.78,1607.58,1768.0,1.0,34979840,98400,81
c08-escaped escaped c07  246.44,247.32,243.0,1.0,104300544,76800,63 248.11,248.49,240.0,1.0,104759296,76800,63 247.28,247.52,234.0,1.0,104448000,76800,63
c08-escaped escaped c08  933.96,936.03,893.0,1.0,132562944,11400000,9499 921.38,925.75,896.0,1.0,132481024,11400000,9499 932.78,934.64,906.0,1.0,132694016,11400000,9499
c09-wide wide c08  1316.64,1335.1,1403.0,1.0,36814848,11401200,9500 1257.83,1263.89,1303.0,1.0,36880384,11401200,9500 1279.21,1284.84,1285.0,1.0,36732928,11401200,9500
c09-wide wide c09  1161.52,1212.03,1573.0,1.0,36716544,11401200,9500 1132.0,1134.31,1447.0,1.0,36929536,11401200,9500 1129.81,1185.61,1476.0,1.0,36700160,11401200,9500
c10-wide wide c09  1122.08,1124.86,1395.0,1.0,36782080,11401200,9500 1139.01,1152.25,1481.0,1.0,36913152,11401200,9500 1123.24,1125.32,1368.0,1.0,36765696,11401200,9500
c10-wide wide c10  620.38,622.24,676.0,1.0,41533440,11401200,9500 624.32,629.82,682.0,1.0,39829504,11401200,9500 614.92,615.75,646.0,1.0,39829504,11401200,9500
c11-fallback fallback c10  155.78,156.05,148.0,1.0,61374464,98400,81 153.29,153.8,147.0,1.0,61079552,98400,81 153.13,153.51,147.0,1.0,61046784,98400,81
c11-fallback fallback c11  156.96,157.69,153.0,1.0,61227008,99600,82 156.66,157.36,154.0,1.0,61259776,99600,82 153.36,153.8,148.0,1.0,61292544,99600,82
c12-default simple c11  3.95,4.01,4.0,1.0,31031296,108000,89 3.79,3.78,3.0,1.0,31260672,108000,89 3.99,3.99,4.0,1.0,30949376,108000,89 4.0,3.99,5.0,1.0,31358976,108000,89 3.98,3.99,4.0,1.0,31260672,108000,89
c12-default simple c12  4.0,4.0,4.0,1.0,31244288,108000,89 3.71,3.71,4.0,1.0,30867456,108000,89 3.91,3.93,4.0,1.0,30982144,108000,89 3.65,3.65,3.0,1.0,31408128,108000,89 3.74,3.74,4.0,1.0,31326208,108000,89
c12-default structured c11  114.41,114.98,145.0,1.0,32980992,3915600,3262 110.35,110.54,131.0,1.0,32735232,3915600,3262 112.58,112.69,137.0,1.0,32784384,3915600,3262 113.79,114.39,140.0,1.0,32768000,3915600,3262 115.19,115.82,144.0,1.0,32931840,3915600,3262
c12-default structured c12  114.64,116.11,166.0,1.0,32751616,3915600,3262 112.67,112.86,137.0,1.0,32964608,3915600,3262 114.75,114.91,142.0,1.0,33177600,3915600,3262 123.94,155.78,263.0,1.0,32768000,3915600,3262 113.98,114.1,142.0,1.0,32817152,3915600,3262
c12-sensitivity simple c11  103.99,104.17,4.0,1.0,33767424,2700000,89 104.77,104.93,4.0,1.0,33767424,2700000,89 101.86,102.06,4.0,1.0,33914880,2700000,89 104.93,105.23,4.0,1.0,34013184,2700000,89 105.64,105.79,4.0,1.0,34242560,2700000,89
c12-sensitivity simple c12  102.83,102.97,4.0,1.0,34095104,2700000,89 109.05,113.03,5.0,1.0,34062336,2700000,89 103.01,103.17,4.0,1.0,34029568,2700000,89 101.4,101.97,4.0,1.0,33996800,2700000,89 101.72,101.86,4.0,1.0,34078720,2700000,89
c12-sensitivity structured c11  2846.3,2852.9,144.0,1.0,33865728,97890000,3262 2854.25,2870.45,150.0,1.0,34340864,97890000,3262 2849.29,2855.15,140.0,1.0,34095104,97890000,3262 2844.71,2850.63,143.0,1.0,34111488,97890000,3262 2853.81,2865.6,148.0,1.0,33898496,97890000,3262
c12-sensitivity structured c12  2846.96,2854.87,144.0,1.0,33996800,97890000,3262 2871.5,2885.99,153.0,1.0,34045952,97890000,3262 2878.04,2894.46,147.0,1.0,33816576,97890000,3262 2852.22,2862.05,144.0,1.0,33914880,97890000,3262 2868.6,2879.27,146.0,1.0,34242560,97890000,3262
c15-plain plain c14  33.12,33.19,32.0,1.0,99123200,11401200,9500 19.26,19.3,18.0,1.0,106954752,11401200,9500 33.87,33.97,32.0,1.0,100057088,11401200,9500 20.56,20.58,19.0,1.0,96485376,11401200,9500 20.25,20.27,24.0,1.0,100532224,11401200,9500
c15-plain plain c15  72.15,72.25,65.0,1.0,96239616,11401200,9500 71.38,71.47,65.0,1.0,95895552,11401200,9500 83.56,83.72,80.0,1.0,96108544,11401200,9500 71.59,71.71,68.0,1.0,100352000,11401200,9500 70.86,70.96,68.0,1.0,96010240,11401200,9500
c16-escaped escaped c15  911.88,913.26,903.0,1.0,132644864,11400000,9499 906.74,909.66,895.0,1.0,132726784,11400000,9499 910.23,914.37,893.0,1.0,132415488,11400000,9499 907.8,909.93,895.0,1.0,132300800,11400000,9499 920.62,922.12,905.0,1.0,132153344,11400000,9499
c16-escaped escaped c16  428.14,430.64,425.0,1.0,130400256,11400000,9499 428.93,429.46,404.0,1.0,130351104,11400000,9499 439.0,440.77,430.0,1.0,130203648,11400000,9499 421.73,422.55,407.0,1.0,130121728,11400000,9499 427.99,428.67,407.0,1.0,130203648,11400000,9499
c17-plain plain c16  84.57,84.66,83.0,1.0,96010240,11401200,9500 86.29,87.21,84.0,1.0,96157696,11401200,9500 84.48,84.64,82.0,1.0,96452608,11401200,9500 83.05,83.24,80.0,1.0,97435648,11401200,9500 70.09,70.3,71.0,1.0,100040704,11401200,9500
c17-plain plain c17  67.23,67.33,64.0,1.0,52248576,11401200,9500 78.65,78.79,75.0,1.0,52264960,11401200,9500 78.35,78.53,76.0,1.0,52084736,11401200,9500 69.17,70.48,69.0,1.0,52117504,11401200,9500 67.09,67.22,62.0,1.0,52264960,11401200,9500
c18-plain plain c17  66.11,66.23,64.0,1.0,51773440,11401200,9500 66.76,66.89,63.0,1.0,52264960,11401200,9500 68.99,69.2,67.0,1.0,51806208,11401200,9500 67.45,67.57,63.0,1.0,51838976,11401200,9500 70.22,70.5,71.0,1.0,52133888,11401200,9500
c18-plain plain c18  14.13,14.19,14.0,1.0,54263808,11401200,9500 13.76,13.81,13.0,1.0,54149120,11401200,9500 14.03,14.05,14.0,1.0,54329344,11401200,9500 27.44,27.51,27.0,1.0,54165504,11401200,9500 15.39,15.44,23.0,1.0,54444032,11401200,9500
c19-plain plain c18  14.28,14.29,15.0,1.0,54378496,11401200,9500 25.89,25.91,26.0,1.0,54198272,11401200,9500 13.43,13.46,14.0,1.0,54296576,11401200,9500 13.98,14.0,14.0,1.0,54132736,11401200,9500 15.43,15.49,18.0,1.0,54001664,11401200,9500
c19-plain plain c19  15.31,15.32,20.0,1.0,57229312,11401200,9500 13.82,13.85,14.0,1.0,57212928,11401200,9500 13.37,13.38,13.0,1.0,57147392,11401200,9500 23.83,23.89,25.0,1.0,57524224,11401200,9500 26.52,26.54,27.0,1.0,57229312,11401200,9500
verified simple head  3.56,3.55,3.0,1.0,31440896,108000,89 3.75,3.75,3.0,1.0,31178752,108000,89 3.74,3.73,3.0,1.0,31064064,108000,89 3.73,3.74,3.0,1.0,31080448,108000,89 3.6,3.6,4.0,1.0,31129600,108000,89
verified simple final  3.94,3.93,4.0,1.0,31244288,108000,89 4.17,4.2,4.0,1.0,31113216,108000,89 4.08,4.13,4.0,1.0,31195136,108000,89 4.09,4.14,4.0,1.0,31309824,108000,89 4.44,4.49,7.0,1.0,31260672,108000,89
verified structured head  115.28,115.86,152.0,1.0,32997376,3915600,3262 122.74,125.15,227.0,1.0,33079296,3915600,3262 114.47,114.82,148.0,1.0,32882688,3915600,3262 114.76,115.15,153.0,1.0,32899072,3915600,3262 114.44,114.77,150.0,1.0,33013760,3915600,3262
verified structured final  113.99,114.19,139.0,1.0,33046528,3915600,3262 116.43,118.22,197.0,1.0,32997376,3915600,3262 114.36,114.54,138.0,1.0,33030144,3915600,3262 114.07,115.23,155.0,1.0,33341440,3915600,3262 115.96,116.27,150.0,1.0,33013760,3915600,3262
verified wide final  492.04,492.99,540.0,1.0,38862848,11401200,9500 491.0,492.66,543.0,1.0,39026688,11401200,9500 495.35,496.55,552.0,1.0,40337408,11401200,9500 497.32,502.82,595.0,1.0,40468480,11401200,9500 502.63,504.8,558.0,1.0,39272448,11401200,9500
verified escaped final  430.22,431.37,419.0,1.0,128860160,11400000,9499 435.36,438.43,432.0,1.0,129122304,11400000,9499 434.93,436.61,432.0,1.0,129105920,11400000,9499 444.68,451.04,510.0,1.0,129073152,11400000,9499 431.81,433.13,417.0,1.0,128909312,11400000,9499
verified fallback final  152.28,152.84,144.0,1.0,52264960,99600,82 150.23,150.67,144.0,1.0,52133888,99600,82 152.59,153.36,149.0,1.0,52576256,99600,82 152.51,152.83,145.0,1.0,52477952,99600,82 151.83,152.41,149.0,1.0,52215808,99600,82
verified plain final  13.99,14.11,13.0,1.0,54558720,11401200,9500 14.68,14.74,15.0,1.0,54050816,11401200,9500 14.31,14.31,14.0,1.0,54329344,11401200,9500 27.03,27.13,26.0,1.0,54132736,11401200,9500 13.5,13.51,12.0,1.0,54247424,11401200,9500
```

### Final medians at 1,200 records

- simple: CPU 3.73 to 4.09 ms, encode p95 3 to 4 us, peak RSS 29.7 to 29.8 MiB.
- structured: CPU 114.76 to 114.36 ms, encode p95 152 to 150 us, peak RSS 31.5 to 31.5 MiB.
- wide: CPU 1340.32 to 495.35 ms, encode p95 1385 to 552 us, peak RSS 35.9 to 37.5 MiB.
- escaped: CPU 248.81 to 434.93 ms, encode p95 237 to 432 us, peak RSS 99.6 to 123.1 MiB. Output 63 to 9499 bytes.
- fallback: CPU 16558.9 to 152.28 ms, encode p95 14478 to 145 us, peak RSS 35.9 to 49.8 MiB.
- plain: CPU 422.94 to 14.31 ms, encode p95 493 to 14 us, peak RSS 31.2 to 51.7 MiB.

Local gem package size: 28,160 to 31,232 bytes.
