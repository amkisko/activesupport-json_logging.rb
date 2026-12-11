require "active_support/core_ext/hash/keys"

require_relative "message_parser"
require_relative "severity"
require_relative "payload_builder"
require_relative "structured_hash_json_encoder"
require_relative "line_budget"

module JsonLogging
  module LineEncoder
    module_function

    def build_line(msg:, severity:, timestamp:, tags:, additional_context:, additional_context_sanitized: false, sanitize_tags: true, max_line_bytes: JsonLogging.max_line_bytes)
      severity_string = Severity.name_for(severity)

      if simple_string_line?(msg, tags, additional_context)
        return simple_string_json_line(
          message: msg,
          severity: severity_string,
          timestamp: timestamp,
          max_line_bytes: max_line_bytes
        )
      end

      if tagged_simple_string_line?(msg, tags, additional_context)
        return tagged_simple_string_json_line(
          message: msg,
          severity: severity_string,
          timestamp: timestamp,
          tags: tags,
          sanitize_tags: sanitize_tags,
          max_line_bytes: max_line_bytes
        )
      end

      if contextual_simple_string_line?(msg, tags, additional_context, additional_context_sanitized: additional_context_sanitized)
        return contextual_simple_string_json_line(
          message: msg,
          severity: severity_string,
          timestamp: timestamp,
          additional_context: additional_context,
          max_line_bytes: max_line_bytes
        )
      end

      if standalone_hash_line?(msg, tags, additional_context)
        return standalone_hash_json_line(
          message: msg,
          severity: severity_string,
          timestamp: timestamp,
          max_line_bytes: max_line_bytes
        )
      end

      if tagged_hash_line?(msg, tags, additional_context)
        return tagged_hash_json_line(
          message: msg,
          severity: severity_string,
          timestamp: timestamp,
          tags: tags,
          sanitize_tags: sanitize_tags,
          max_line_bytes: max_line_bytes
        )
      end

      if contextual_hash_line?(msg, tags, additional_context, additional_context_sanitized: additional_context_sanitized)
        return contextual_hash_json_line(
          message: msg,
          severity: severity_string,
          timestamp: timestamp,
          additional_context: additional_context,
          max_line_bytes: max_line_bytes
        )
      end

      sev = severity_string
      payload = PayloadBuilder.build_base_payload(msg, severity: sev, timestamp: timestamp)
      unless tags.empty? && PayloadBuilder.empty_additional_context?(additional_context)
        payload = PayloadBuilder.merge_context(
          payload,
          additional_context: additional_context,
          tags: tags,
          additional_context_sanitized: additional_context_sanitized,
          sanitize_tags: sanitize_tags
        )
      end
      to_json_line(payload, max_line_bytes: max_line_bytes)
    end

    def to_json_line(payload_hash, max_line_bytes: JsonLogging.max_line_bytes)
      compacted = payload_hash.compact
      json_payload = string_keyed_structure?(compacted) ? compacted : compacted.deep_stringify_keys
      dump_line(json_payload, max_line_bytes: max_line_bytes)
    end

    def dump_line(payload, max_line_bytes:)
      LineBudget.encode_payload(payload, max_line_bytes: max_line_bytes)
    end

    def string_keyed_structure?(object)
      case object
      when Hash
        object.keys.all?(String) && object.values.all? { |value| string_keyed_structure?(value) }
      when Array
        object.all? { |value| string_keyed_structure?(value) }
      else
        true
      end
    end

    def simple_string_line?(message, tags, additional_context)
      message.is_a?(String) &&
        !MessageParser.json_string?(message) &&
        tags.respond_to?(:empty?) && tags.empty? &&
        additional_context.respond_to?(:empty?) && additional_context.empty?
    end

    def simple_string_json_line(message:, severity:, timestamp:, max_line_bytes:)
      sanitized_message = Sanitizer.sanitize_string(message)
      dump_line(
        {"message" => sanitized_message, "severity" => severity, "timestamp" => timestamp},
        max_line_bytes: max_line_bytes
      )
    end

    def tagged_simple_string_line?(message, tags, additional_context)
      message.is_a?(String) &&
        !MessageParser.json_string?(message) &&
        tags.respond_to?(:empty?) && !tags.empty? &&
        additional_context.respond_to?(:empty?) && additional_context.empty?
    end

    def tagged_simple_string_json_line(message:, severity:, timestamp:, tags:, sanitize_tags:, max_line_bytes:)
      sanitized_message = Sanitizer.sanitize_string(message)
      prepared_tags = if sanitize_tags
        t = Sanitizer.prepare_tags(tags, tag_source: :line_encoder_tagged_simple)
        t.uniq
      else
        tags
      end
      dump_line(
        {
          "message" => sanitized_message,
          "severity" => severity,
          "timestamp" => timestamp,
          "tags" => prepared_tags
        },
        max_line_bytes: max_line_bytes
      )
    end

    def contextual_simple_string_line?(message, tags, additional_context, additional_context_sanitized:)
      message.is_a?(String) &&
        !MessageParser.json_string?(message) &&
        tags.respond_to?(:empty?) && tags.empty? &&
        !PayloadBuilder.empty_additional_context?(additional_context) &&
        additional_context_sanitized
    end

    def contextual_simple_string_json_line(message:, severity:, timestamp:, additional_context:, max_line_bytes:)
      sanitized_message = Sanitizer.sanitize_string(message)
      payload = {
        "message" => sanitized_message,
        "severity" => severity,
        "timestamp" => timestamp
      }
      context = PayloadBuilder.context_payload_portion(additional_context)
      payload["context"] = context unless context.empty?
      dump_line(payload, max_line_bytes: max_line_bytes)
    end

    def standalone_hash_line?(message, tags, additional_context)
      hash_message?(message) &&
        tags.respond_to?(:empty?) && tags.empty? &&
        additional_context.respond_to?(:empty?) && additional_context.empty?
    end

    def hash_message?(message)
      message.is_a?(Hash) || (message.respond_to?(:to_hash) && !message.is_a?(String))
    end

    def standalone_hash_json_line(message:, severity:, timestamp:, max_line_bytes:)
      hash = message.is_a?(Hash) ? message : message.to_hash
      line = StructuredHashJsonEncoder.try_encode_line(
        hash,
        severity: severity,
        timestamp: timestamp,
        max_line_bytes: max_line_bytes
      )
      return line if line

      payload = Sanitizer.sanitize_hash(hash)
      payload["severity"] = severity
      payload["timestamp"] = timestamp
      dump_line(payload, max_line_bytes: max_line_bytes)
    end

    def tagged_hash_line?(message, tags, additional_context)
      hash_message?(message) &&
        tags.respond_to?(:empty?) && !tags.empty? &&
        additional_context.respond_to?(:empty?) && additional_context.empty?
    end

    def tagged_hash_json_line(message:, severity:, timestamp:, tags:, sanitize_tags:, max_line_bytes:)
      hash = message.is_a?(Hash) ? message : message.to_hash
      prepared_tags = if sanitize_tags
        Sanitizer.prepare_tags(tags, tag_source: :line_encoder_tagged_hash)
      else
        tags
      end
      merged_tags = (Array(hash[:tags] || hash["tags"]) + prepared_tags).uniq
      field_overrides = {"tags" => merged_tags}

      line = StructuredHashJsonEncoder.try_encode_line(
        hash,
        severity: severity,
        timestamp: timestamp,
        field_overrides: field_overrides,
        max_line_bytes: max_line_bytes
      )
      return line if line

      payload = Sanitizer.sanitize_hash(hash)
      payload["severity"] = severity
      payload["timestamp"] = timestamp
      payload["tags"] = merged_tags
      dump_line(payload, max_line_bytes: max_line_bytes)
    end

    def contextual_hash_line?(message, tags, additional_context, additional_context_sanitized:)
      hash_message?(message) &&
        tags.respond_to?(:empty?) && tags.empty? &&
        !PayloadBuilder.empty_additional_context?(additional_context) &&
        additional_context_sanitized
    end

    def contextual_hash_json_line(message:, severity:, timestamp:, additional_context:, max_line_bytes:)
      hash = message.is_a?(Hash) ? message : message.to_hash
      context = PayloadBuilder.context_payload_portion(additional_context)
      merged_context = {}
      unless context.empty?
        existing_context = hash[:context] || hash["context"]
        merged_context = existing_context.is_a?(Hash) ? existing_context.merge(context) : context
      end
      field_overrides = merged_context.empty? ? {} : {"context" => merged_context}

      line = StructuredHashJsonEncoder.try_encode_line(
        hash,
        severity: severity,
        timestamp: timestamp,
        field_overrides: field_overrides,
        max_line_bytes: max_line_bytes
      )
      return line if line

      payload = Sanitizer.sanitize_hash(hash)
      payload["severity"] = severity
      payload["timestamp"] = timestamp
      unless merged_context.empty?
        existing_context = payload["context"].is_a?(Hash) ? payload["context"] : {}
        payload["context"] = existing_context.merge(merged_context)
      end
      dump_line(payload, max_line_bytes: max_line_bytes)
    end

    def deep_stringify_structure(obj)
      case obj
      when Hash
        obj.deep_stringify_keys
      when Array
        obj.map { |v| deep_stringify_structure(v) }
      else
        obj
      end
    end
  end
end
