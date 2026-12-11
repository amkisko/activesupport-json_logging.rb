require "json"

module JsonLogging
  # Opt-in encode-after byte budget for a single JSON log line (RFC-0002).
  module LineBudget
    TRUNCATED_FLAG = "truncated"
    TRUNCATED_PAYLOAD = {TRUNCATED_FLAG => true}.freeze
    TRUNCATED_JSON = JSON.generate(TRUNCATED_PAYLOAD).freeze
    MIN_BYTES = TRUNCATED_JSON.bytesize
    ELLIPSIS = "...[truncated]"
    PROTECTED_TOP_LEVEL_KEYS = %w[severity timestamp name truncated].freeze
    MAX_SHRINK_ROUNDS = 64
    JSON_WHITESPACE = "\t\r\n ".bytes.freeze
    JSON_START_BYTES = '[{"-0123456789ntf'.bytes.freeze

    module_function

    def validate_limit!(value)
      return if value.is_a?(Integer) && value >= MIN_BYTES

      raise ArgumentError, "max_line_bytes must be an Integer of at least #{MIN_BYTES}"
    end

    def encode_payload(payload, max_line_bytes:)
      json = JSON.generate(payload)
      return "#{json}\n" if within_budget?(json, max_line_bytes)

      "#{shrink_until_within(deep_copy(payload), max_bytes: max_line_bytes)}\n"
    end

    def cap_json_line(line, max_line_bytes:)
      return line if max_line_bytes.nil?

      has_newline = line.end_with?("\n")
      newline_bytes = if has_newline
        (line.getbyte(-2) == 13) ? 2 : 1
      else
        0
      end
      return line if line.bytesize - newline_bytes <= max_line_bytes

      capped = cap_content(line, max_line_bytes)
      has_newline ? "#{capped}\n" : capped
    end

    def cap_content(content, max_bytes)
      start = 0
      start += 1 while JSON_WHITESPACE.include?(content.getbyte(start))
      return truncate_utf8(content, max_bytes) unless JSON_START_BYTES.include?(content.getbyte(start))

      # Structured encoding appends logger metadata after caller fields.
      payload = JSON.parse(content, allow_duplicate_key: true)
      payload.is_a?(Hash) ? shrink_until_within(payload, max_bytes: max_bytes) : TRUNCATED_JSON
    rescue JSON::NestingError
      TRUNCATED_JSON
    rescue JSON::ParserError
      truncate_utf8(content, max_bytes)
    end

    def within_budget?(json, max_line_bytes)
      max_line_bytes.nil? || json.bytesize <= max_line_bytes
    end

    def shrink_until_within(payload, max_bytes:)
      payload[TRUNCATED_FLAG] = true

      json = JSON.generate(payload)
      overflow = json.bytesize - max_bytes
      return json if overflow <= 0

      leaves = []
      collect_string_leaves(payload, leaves, root: true)
      MAX_SHRINK_ROUNDS.times do
        leaf = leaves.max_by(&:first)
        break if leaf.nil? || leaf.first.zero?

        _, parent, key = leaf
        value = parent[key]
        encoded = JSON.generate(value)
        shortened = shortened_string(value, encoded: encoded, overflow: overflow)
        parent[key] = shortened
        leaf[0] = shortened.bytesize

        overflow -= encoded.bytesize - JSON.generate(shortened).bytesize
        break if overflow <= 0
      end

      if overflow <= 0
        json = JSON.generate(payload)
        return json if json.bytesize <= max_bytes
      end

      JSON.generate(fallback_payload(original: payload, max_bytes: max_bytes))
    end

    def shortened_string(value, overflow:, encoded: JSON.generate(value))
      value = value.encode(Encoding::UTF_8)
      encoded_bytes = encoded.bytesize - 2
      prefix_budget = encoded_bytes - overflow - ELLIPSIS.bytesize
      return "" if prefix_budget.negative?

      prefix = if encoded_bytes == value.bytesize
        truncate_utf8(value, prefix_budget)
      else
        escaped_prefix = truncate_utf8(encoded, prefix_budget + 1)
        JSON.parse("#{trim_partial_escape(escaped_prefix)}\"")
      end
      prefix + ELLIPSIS
    end

    def trim_partial_escape(prefix)
      slash = prefix.byterindex("\\")
      return prefix unless slash

      tail_bytes = prefix.bytesize - slash
      partial_unicode_escape = tail_bytes < 6 && prefix.getbyte(slash + 1) == "u".ord
      return prefix unless tail_bytes == 1 || partial_unicode_escape

      # Paired backslashes encode a literal backslash. Only an unpaired one starts an escape.
      run_start = slash
      run_start -= 1 while prefix.getbyte(run_start - 1) == "\\".ord
      (slash - run_start).even? ? prefix.byteslice(0, slash) : prefix
    end

    def fallback_payload(original:, max_bytes:)
      payload = {TRUNCATED_FLAG => true, "message" => "log line exceeded line byte limit"}
      %w[severity timestamp name].each do |key|
        payload[key] = original[key] if original.key?(key)
      end

      overflow = JSON.generate(payload).bytesize - max_bytes
      return payload if overflow <= 0

      shortened = shortened_string(payload["message"], overflow: overflow)
      unless shortened.empty?
        payload["message"] = shortened
        return payload
      end

      payload.delete("message")
      return payload if JSON.generate(payload).bytesize <= max_bytes

      TRUNCATED_PAYLOAD
    end

    def collect_string_leaves(container, leaves, root: false)
      keys = container.is_a?(Hash) ? container.each_key : container.each_index
      keys.each do |key|
        next if root && PROTECTED_TOP_LEVEL_KEYS.include?(key.to_s)

        value = container[key]
        case value
        when String
          leaves << [value.bytesize, container, key] unless value.empty?
        when Hash, Array
          collect_string_leaves(value, leaves)
        end
      end
    end

    def deep_copy(object)
      case object
      when Hash
        object.each_with_object({}) do |(key, value), copy|
          copy[key] = deep_copy(value)
        end
      when Array
        object.map { |value| deep_copy(value) }
      else
        object
      end
    end

    def truncate_utf8(string, max_bytes)
      return "" if max_bytes <= 0

      string.byteslice(0, max_bytes).force_encoding(Encoding::UTF_8).scrub("")
    end
  end
end
