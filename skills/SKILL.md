---
name: rubric-llm
description: Use RubricLLM to evaluate LLM and RAG answers, compare systems, score retrieval, or write Ruby test assertions.
---

# RubricLLM

For offline retrieval scoring, pass ranked and relevant document IDs to `RubricLLM.evaluate_retrieval(retrieved:, relevant:).precision_at_k(5)`.

## Configure the judge

Reuse the application's RubyLLM credentials. Ask before live calls, which send samples to the provider and may incur charges.

```ruby
require "rubric_llm"

RubricLLM.configure do |config|
  config.judge_model = "gpt-6.3-astra"
  config.judge_provider = :openai
  config.thinking_effort = :medium
end
```

Omit `thinking_effort` to use `RUBRIC_THINKING_EFFORT`. If unset, only OpenAI's `gpt-6.3-astra` defaults to `:medium`. Set `nil` to let the provider choose.

For a single evaluation, customize `RubricLLM.config.dup` and pass it as `config:`.

## Score an answer

Pass `question:` and `answer:` for every sample. Required `context:` must be non-empty. Omitting `metrics:` runs all six metrics.

| Class in `RubricLLM::Metrics` | What it checks | Extra input |
| --- | --- | --- |
| `Relevance` | Answer addresses the question | None |
| `Faithfulness` | Fraction of answer claims supported by context | `context` |
| `Correctness` | Agreement with the reference, including completeness | `ground_truth` |
| `FactualAccuracy` | Contradictions with the reference, ignoring omissions | `ground_truth` |
| `ContextPrecision` | Fraction of retrieved chunks relevant to the question | `context` |
| `ContextRecall` | Fraction of reference facts covered by context | `context`, `ground_truth` |

```ruby
result = RubricLLM.evaluate(
  question: "How long is the warranty?",
  answer: "Two years.",
  context: ["The warranty lasts 24 months."],
  ground_truth: "24 months",
  metrics: [RubricLLM::Metrics::Faithfulness, RubricLLM::Metrics::Correctness]
)

raise "Evaluation failed: #{result.errors}" unless result.valid?
raise "Missing metric score" if result.scores.value?(nil)

puts result.scores
puts result.details.dig(:correctness, :reasoning)
puts result.pass?(threshold: 0.8) ? "Pass" : "Review"
```

`pass?` requires no errors and applies the threshold to `overall`, the mean of available scores. Check `result.scores` individually when every metric must pass.

## Compare systems

1. Run `RubricLLM.evaluate_batch(dataset, metrics:)` for each system with the same judge, metrics, questions, and references.
2. Inspect each report's `failures(threshold: 0.8)`.
3. Read score changes and adjusted p-values in `RubricLLM.compare(baseline, candidate).summary`. Reports pair by question text and drop unmatched samples.

## Tests and custom metrics

| Framework | Require | Include | Example |
| --- | --- | --- | --- |
| Minitest | `rubric_llm/minitest` | `RubricLLM::Assertions` | `assert_faithful answer, context` |
| RSpec | `rubric_llm/rspec` | `RubricLLM::RSpecMatchers` | `expect(answer).to be_correct_for(ground_truth)` |

Both call the judge. Stub it in unit tests. This repo provides `RubyLLMStub` in `test/test_helper.rb`.

For a [custom metric](../examples/llm_as_judge_custom_metric.rb), subclass `RubricLLM::Metrics::Base` and implement `call` returning `{ score:, details: }` with a score between 0 and 1.
