# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "json"
require "rubric_llm"
require "minitest/autorun"

# Stub for RubyLLM chat that returns predictable JSON responses.
module RubyLLMStub
  class FakeModel
    attr_reader :capabilities, :metadata

    def initialize(capabilities: ["structured_output"], metadata: {})
      @capabilities = capabilities.map(&:to_s)
      @metadata = metadata
    end

    def supports?(capability)
      capabilities.include?(capability.to_s)
    end
  end

  class FakeResponse
    attr_reader :content

    def initialize(content)
      @content = content
    end
  end

  class FakeChat
    attr_accessor :response_content
    attr_reader :last_system_prompt, :last_user_prompt, :last_attachments, :last_schema,
                :last_temperature, :last_max_output_tokens, :last_thinking, :call_count, :model

    def initialize(response_content: '{"score": 0.9, "reasoning": "test"}', fail_times: 0, error_class: RuntimeError,
                   model: nil)
      @response_content = response_content
      @fail_times = fail_times
      @error_class = error_class
      @model = model || FakeModel.new
      @call_count = 0
    end

    def with_temperature(temperature)
      @last_temperature = temperature
      self
    end

    def with_instructions(instructions, append: false, cache_until_here: false)
      @cache_until_here = cache_until_here
      @last_system_prompt =
        if append && @last_system_prompt
          "#{@last_system_prompt}\n#{instructions}"
        else
          instructions
        end
      self
    end

    def ask(message = nil, with: nil, &)
      @call_count += 1
      @last_user_prompt = message
      @last_attachments = with

      Array(with).compact.each do |attachment|
        next unless attachment.is_a?(String)
        next if File.exist?(attachment)

        raise Errno::ENOENT, attachment
      end

      raise @error_class, "transient failure" if @call_count <= @fail_times

      FakeResponse.new(response_content)
    end

    def with_max_output_tokens(max_output_tokens)
      @last_max_output_tokens = max_output_tokens
      self
    end

    # Match RubyLLM's public signatures even for options the judge leaves unset.
    def with_thinking(enabled = true, **options) # rubocop:disable Style/OptionalBooleanParameter
      @last_thinking = { enabled:, **options }
      self
    end

    def with_schema(schema = nil, validate: nil, retries: 1, **json_schema) # rubocop:disable Lint/UnusedMethodArgument
      @last_schema = json_schema.empty? ? schema : json_schema
      self
    end
  end

  def chat(...)
    RubyLLMStub.fake_chat || FakeChat.new
  end

  class << self
    attr_accessor :fake_chat

    def reset!
      self.fake_chat = nil
    end
  end
end

# RubyLLM errors read RubyLLM.config, so stub only the chat entry point.
RubyLLM.singleton_class.prepend(RubyLLMStub)

module TestSetup
  def setup
    @config_env = ENV.keys.grep(/\ARUBRIC_/).to_h { |key| [key, ENV.delete(key)] }
    RubyLLMStub.reset!
    RubricLLM.reset_configuration!
  end

  def teardown
    ENV.update(@config_env)
    RubyLLMStub.reset!
    RubricLLM.reset_configuration!
  end

  def stub_judge_response(json_string)
    chat = RubyLLMStub::FakeChat.new(response_content: json_string)
    RubyLLMStub.fake_chat = chat
  end
end
