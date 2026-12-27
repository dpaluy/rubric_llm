# frozen_string_literal: true

module RubricLLM
  class Config
    DEFAULT_JUDGE_MODEL = "gpt-6.2-sol"
    UNSET = Object.new.freeze
    private_constant :UNSET

    attr_accessor :judge_model, :judge_provider, :temperature, :max_tokens, :custom_prompt,
                  :max_retries, :retry_base_delay, :concurrency
    attr_writer :thinking_effort

    def initialize(judge_model: nil, judge_provider: nil, # rubocop:disable Metrics/ParameterLists
                   temperature: Float(ENV.fetch("RUBRIC_TEMPERATURE", "0.0")), max_tokens: nil,
                   custom_prompt: nil, max_retries: nil, retry_base_delay: nil, concurrency: nil, validate: false,
                   thinking_effort: ENV.fetch("RUBRIC_THINKING_EFFORT", UNSET))
      @judge_model = judge_model || ENV.fetch("RUBRIC_JUDGE_MODEL", DEFAULT_JUDGE_MODEL)
      @judge_provider = (judge_provider || ENV.fetch("RUBRIC_JUDGE_PROVIDER", "openai")).to_sym
      @temperature = temperature
      @thinking_effort = thinking_effort
      @max_tokens = max_tokens || Integer(ENV.fetch("RUBRIC_MAX_TOKENS", "4096"))
      @custom_prompt = custom_prompt
      @max_retries = max_retries || Integer(ENV.fetch("RUBRIC_MAX_RETRIES", "2"))
      @retry_base_delay = retry_base_delay || Float(ENV.fetch("RUBRIC_RETRY_BASE_DELAY", "1.0"))
      @concurrency = concurrency || Integer(ENV.fetch("RUBRIC_CONCURRENCY", "1"))
      validate! if validate
    end

    def self.from_env
      new
    end

    # Resolve the default after configuration so changing judges doesn't carry Sol's effort over.
    def thinking_effort
      return @thinking_effort unless @thinking_effort.equal?(UNSET)

      :medium if judge_provider == :openai && judge_model == DEFAULT_JUDGE_MODEL
    end

    def validate!
      validate_judge_model
      validate_judge_provider
      validate_temperature
      validate_thinking_effort
      validate_max_tokens
      validate_max_retries
      validate_retry_base_delay
      validate_concurrency
      self
    end

    def to_h
      {
        judge_model:,
        judge_provider:,
        temperature:,
        thinking_effort:,
        max_tokens:,
        custom_prompt:,
        max_retries:,
        retry_base_delay:,
        concurrency:
      }
    end

    private

    def validate_judge_model
      return unless judge_model.nil? || judge_model.to_s.strip.empty?

      raise ConfigurationError, "judge_model must be a non-empty string"
    end

    def validate_judge_provider
      return if judge_provider.is_a?(Symbol)

      raise ConfigurationError, "judge_provider must be a symbol"
    end

    def validate_temperature
      return if temperature.nil? || (temperature.is_a?(Numeric) && temperature.between?(0.0, 2.0))

      raise ConfigurationError, "temperature must be nil or between 0.0 and 2.0"
    end

    def validate_thinking_effort
      return if thinking_effort.nil?
      return if (thinking_effort.is_a?(String) || thinking_effort.is_a?(Symbol)) && !thinking_effort.to_s.strip.empty?

      raise ConfigurationError, "thinking_effort must be nil or a non-empty string or symbol"
    end

    def validate_max_tokens
      return if max_tokens.is_a?(Integer) && max_tokens.positive?

      raise ConfigurationError, "max_tokens must be a positive integer"
    end

    def validate_max_retries
      return if max_retries.is_a?(Integer) && max_retries >= 0

      raise ConfigurationError, "max_retries must be a non-negative integer"
    end

    def validate_retry_base_delay
      return if retry_base_delay.is_a?(Numeric) && retry_base_delay >= 0

      raise ConfigurationError, "retry_base_delay must be a non-negative number"
    end

    def validate_concurrency
      return if concurrency.is_a?(Integer) && concurrency.positive?

      raise ConfigurationError, "concurrency must be a positive integer"
    end
  end
end
