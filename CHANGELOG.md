# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.10.0] - 2026-12-27

### Added

- Support [Ruby 4.1.0](https://www.ruby-lang.org/en/news/2026/12/25/ruby-4-1-0-released/) and test Ruby 4.1 in CI alongside 3.4 and 4.0.

### Changed

- Require RubyLLM `~> 2.3` (>= 2.3.0, < 3.0). Ruby 3.4 and later remain supported.
- Change the default OpenAI judge from `gpt-4o` to [`gpt-6.3-astra`](https://developers.openai.com/api/docs/models/gpt-6.3-astra) with `medium` reasoning effort. Other judges keep their provider defaults. Override effort with `thinking_effort` or `RUBRIC_THINKING_EFFORT`. Explicit `nil` leaves effort to the provider.
- Omit temperature when RubyLLM marks the model as incompatible, including GPT-6.3 Astra. This applies even to an explicitly configured temperature.
- Follow [RubyLLM 2.3's error handling](https://rubyllm.com/upgrading/#a-spent-quota-raises-paymentrequirederror). OpenAI's HTTP 429 `insufficient_quota` fails after one request. HTTP 408 and 520–524 now use both retry budgets alongside ordinary 429 rate limits, 500, 502–504, and 529.

### Upgrading

- Review any explicit model pins before [OpenAI retires `gpt-4o` and `gpt-4.1` on January 14, 2027](https://developers.openai.com/api/docs/deprecations#2026-10-14-gpt-4-series-model-deprecations). Recheck score thresholds, latency, and cost when switching judges.
- Check [GPT-6.3 Astra's supported reasoning efforts](https://developers.openai.com/api/docs/guides/reasoning#reasoning-effort). For `max`, use the Responses API. Chat Completions may reject that value.
- If you persist chats with RubyLLM on Rails, follow the [RubyLLM upgrade steps](https://rubyllm.com/upgrading/) one minor version at a time.

## [0.9.0] - 2026-10-14

### Changed

- Require RubyLLM `~> 2.1`, `>= 2.1.1` (>= 2.1.1, < 3.0), excluding 2.1.0's fresh-install Faraday dependency resolution defect; Ruby >= 3.4 remains supported
- Verify RubyLLM 2.1's shared transport connections with offline real-client contracts: outer judge retries retain their HTTP attempt budgets, while independent judge requests keep credentials and conversation history separate

## [0.8.0] - 2026-09-22

### Changed

- Calculate faithfulness, context precision, and context recall scores from the judge's item-level decisions instead of its suggested score
- Define scoring criteria for correctness, relevance, and factual accuracy, with factual accuracy measuring contradictions against the reference rather than missing facts
- Reject missing or malformed metric details, including missing reasoning, empty claim or fact lists, invalid context indices, and factual accuracy scores that conflict with their discrepancy lists. Context indices must be 1-based integers. Evaluation returns `nil` with an error for these responses; direct metric calls raise `JudgeError`

## [0.7.0] - 2026-09-22

### Added

- Optional `thinking_effort` configuration and `RUBRIC_THINKING_EFFORT` environment variable for judge reasoning models, passed to RubyLLM's `with_thinking(effort: ...)`. The default leaves thinking controls unchanged; explicit `nil` ignores the environment variable

## [0.6.0] - 2026-09-18

### Changed

- Support stable RubyLLM 2.x with the `~> 2.0` dependency requirement, replacing the exact release-candidate pin
- Retain the RubyLLM 2 migration behavior introduced in 0.6.0.rc1, including optional temperature and provider protocol configuration

## [0.6.0.rc1] - 2026-09-08

This prerelease targets RubyLLM `2.0.0.rc1` and supports RubyLLM 2 only. Applications that use RubyLLM 1.x should stay on RubricLLM `0.5.x`. Stable `0.6.0` waits for the final RubyLLM 2.0 release and the complete Ruby 3.4 and 4.0 test matrix.

### Changed

- Require the exact RubyLLM `2.0.0.rc1` prerelease while the compatibility release is under review; Ruby >= 3.4 remains supported
- Keep `max_tokens` and `RUBRIC_MAX_TOKENS` as the public RubricLLM setting while RubyLLM maps the limit to the selected provider and protocol
- Treat explicit `temperature: nil` as an instruction to omit temperature from the provider request. Before 0.6.0.rc1, it selected `RUBRIC_TEMPERATURE` or `0.0`; an omitted temperature still reads `RUBRIC_TEMPERATURE` and defaults to `0.0`
- Use OpenAI Responses by default through RubyLLM 2. OpenAI-compatible gateways that only accept Chat Completions can set `config.openai_protocol = :chat_completions`
- Keep RubyLLM transport retries and RubricLLM judge retries separate. With RubyLLM's default `config.max_retries = 3` and RubricLLM's default `max_retries: 2`, a retryable metric failure can produce up to `(3 + 1) * (2 + 1) = 12` HTTP attempts
- Keep Rails persistence migrations separate. Applications that use RubyLLM's Rails records must follow RubyLLM's upstream 2.0 migration guide

## [0.5.0] - 2026-08-23

### Fixed

- The RSpec `hallucinate` matcher no longer reports a hallucination when the judge returns no score. A failed judge call previously read as a positive match and failed the build with a false verdict
- `Comparison` pairs samples by `sample[:question]` instead of array position. Two reports built from the same dataset in a different order produced an invalid paired t-test. Questions present in only one report are dropped with a warning
- `Judge#call` retries only transient failures (`RubyLLM::RateLimitError`, `ServerError`, `ServiceUnavailableError`, `OverloadedError`). A bad API key, an exhausted quota, an over-long prompt, or a judge contract violation now fails on the first attempt instead of sleeping through the full retry schedule. Transport timeouts and connection resets are left to RubyLLM's connection, which already retries them
- `ContextPrecision` and `ContextRecall` drop blank and whitespace-only context chunks and return a `No context provided` error when nothing usable remains, matching `Faithfulness`
- `Statistics.two_tailed_p` rescues only `Math::DomainError`, `ZeroDivisionError`, and `FloatDomainError`. It previously swallowed every `StandardError` and returned 1.0
- A paired t-test over a constant difference returns 1.0 instead of a spurious near-zero p-value caused by float error in the variance
- The RSpec `hallucinate` matcher renders a missing score as `nil` in its failure message instead of an empty string

### Removed

- The `Comparison` constructor no longer warns about reports of different sizes. Different sizes are fine when the questions match, and equal sizes can still drop every pair when they do not. The pairing warnings report what is actually dropped

### Added

- Holm-Bonferroni correction across metrics in `Comparison`. Each result carries `:p_value_adjusted` next to the raw `:p_value`, `#summary` prints a `p-adj` column, and `#significant_improvements` / `#significant_regressions` test the adjusted value. Six independent tests at alpha 0.05 gave a family-wise false-positive rate near 26%
- `RubricLLM::Statistics`, a module holding the paired t-test, the two-tailed p-value, the Holm adjustment, and the incomplete beta function. No LLM calls, no state
- `Metrics::Base.normalize_context`, the single definition of usable context

### Changed

- The Minitest `assert_faithful` and `refute_hallucination` helpers and the RSpec `be_faithful` and `hallucinate` matchers raise `ArgumentError` on an empty or blank context instead of returning a verdict that no judge produced

## [0.4.0] - 2026-07-11

### Added

- `RubricLLM.evaluate_batch` validates every sample upfront (must be a Hash with non-nil `:question` and `:answer`, string or symbol keys) and raises `ArgumentError` with the offending index before any LLM call, so sequential and concurrent modes fail identically and without API spend

### Changed

- Add `csv` as a runtime dependency; `csv` moved from a default gem to a bundled gem in Ruby 3.4, so consumers previously hit a `LoadError` on `Report#export_csv`
- Require `ruby_llm ~> 1.16`

## [0.3.0] - 2026-07-11

### Changed

- `Result#pass?` now returns `false` when any metric errored during evaluation (fail-closed for CI gating)
- `Report#worst` now ranks results with no valid scores as worst instead of best

### Added

- `Result#errors` and `Result#valid?` expose per-metric judge failures
- `Result#to_h` and report JSON exports include metric error information
- Report summaries show a metric error count line when evaluation errors occurred

## [0.2.0] - 2026-07-11

### Changed

- Enforce schema-backed judge responses through RubyLLM structured output when supported
- Raise `RubricLLM::JudgeError` for empty, malformed, missing-score, non-numeric, or out-of-range judge responses instead of returning `nil` or clamping invalid scores
- Require `ruby_llm ~> 1.13` for named schema payload support in structured output
- Record judge failures per metric in `RubricLLM.evaluate` and `RubricLLM.evaluate_batch` as a `nil` score with the error message in details and continue the run, while non-judge errors propagate
- Remove dead score clamping and nil-response guards from LLM metrics now that the judge validates the response contract

## [0.1.2] - 2026-04-30

### Added

- Add standalone LLM-as-Judge examples for RAG scoring, batch reports, model comparison, custom metrics, and Minitest assertions

## [0.1.1] - 2026-03-24

### Fixed

- Use RubyLLM system instructions instead of the attachment API when calling the judge
- Roll back invalid global configuration changes when `RubricLLM.configure` validation fails
- Accept string-keyed batch dataset hashes in sequential and concurrent evaluation
- Stabilize Student's t-test p-value calculation for small deltas and ordinary sample sizes

## [0.1.0] - 2026-03-24

### Added

- LLM-as-Judge evaluation via RubyLLM (provider-agnostic)
- Built-in metrics: Faithfulness, Relevance, Correctness, ContextPrecision, ContextRecall, FactualAccuracy
- Pluggable metric interface (`RubricLLM::Metrics::Base`)
- Single-sample evaluation (`RubricLLM.evaluate`)
- Batch evaluation with reports (`RubricLLM.evaluate_batch`)
- A/B model comparison with paired t-tests (`RubricLLM.compare`)
- Retrieval metrics without LLM calls (`RubricLLM.evaluate_retrieval`)
- Minitest assertions (`RubricLLM::Assertions`)
- RSpec matchers (`RubricLLM::RSpecMatchers`)
- CSV and JSON export for reports
