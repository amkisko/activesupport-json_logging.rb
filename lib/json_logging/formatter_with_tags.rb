module JsonLogging
  # Formatter proxy that delegates current_tags to the logger
  # This is needed for ActiveJob which expects logger.formatter.current_tags
  # Also implements call to ensure JSON formatting when formatter is used directly
  class FormatterWithTags
    def initialize(logger)
      @logger = logger
    end

    def current_tags
      # If LocalTagStorage is extended on this formatter, use its tag_stack
      # This matches Rails' TaggedLogging behavior where tag_stack attribute shadows the method
      if (stack = current_tag_stack)
        stack.tags
      else
        @logger.send(:current_tags)
      end
    end

    def call(severity, timestamp, progname, msg)
      LineEncoder.build_line(
        msg: msg,
        severity: severity,
        timestamp: Helpers.normalize_timestamp(timestamp),
        tags: current_tags,
        additional_context: JsonLogging.additional_context_for_payload,
        additional_context_sanitized: true,
        sanitize_tags: false,
        max_line_bytes: @logger.max_line_bytes
      )
    rescue => e
      build_fallback_output(severity, timestamp, msg, e)
    end

    def push_tags(*tags)
      # If LocalTagStorage is present, use it; otherwise use logger's thread-local storage
      if (stack = current_tag_stack)
        stack.push_tags(tags)
      else
        @logger.send(:push_tags, tags)
      end
    end

    # Support tagged blocks for formatter
    def tagged(*tags)
      if block_given?
        if (stack = current_tag_stack)
          pushed_count = stack.push_tags(tags).size
          begin
            yield @logger
          ensure
            stack.pop_tags(pushed_count)
          end
        else
          previous = @logger.send(:current_tags).dup
          @logger.send(:push_tags, tags)
          begin
            yield @logger
          ensure
            @logger.send(:set_tags, previous)
          end
        end
      else
        if (stack = current_tag_stack)
          stack.push_tags(tags)
        else
          @logger.send(:push_tags, tags)
        end
        self
      end
    end

    private

    # Returns the current tag_stack to use, checking in order:
    # 1. This formatter's tag_stack (if LocalTagStorage is extended)
    # 2. Logger's formatter's tag_stack (if it has LocalTagStorage)
    # 3. nil (fall back to thread-local storage)
    def current_tag_stack
      if respond_to?(:tag_stack, true) && instance_variable_defined?(:@tag_stack)
        tag_stack
      elsif logger_formatter_has_tag_stack?
        @logger.formatter.tag_stack
      end
    end

    def logger_formatter_has_tag_stack?
      @logger.formatter.respond_to?(:tag_stack, true) &&
        @logger.formatter.instance_variable_defined?(:@tag_stack)
    end

    def build_fallback_output(severity, timestamp, msg, error)
      timestamp_str = Helpers.normalize_timestamp(timestamp)
      fallback_payload = {
        timestamp: timestamp_str,
        severity: Severity.name_for(severity),
        message: Sanitizer.sanitize_string(Helpers.safe_string(msg)),
        formatter_error: {
          class: Sanitizer.sanitize_string(error.class.name),
          message: Sanitizer.sanitize_string(Helpers.safe_string(error.message))
        }
      }
      LineEncoder.to_json_line(fallback_payload, max_line_bytes: @logger.max_line_bytes)
    end
  end
end
