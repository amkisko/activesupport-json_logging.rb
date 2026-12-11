module JsonLogging
  # IO-like wrapper that applies LineBudget to complete written lines (RFC-0002).
  class LineCappedDevice
    def initialize(io, max_line_bytes)
      @io = io
      @max_line_bytes = max_line_bytes
    end

    def write(data)
      @io.write(LineBudget.cap_json_line(data.to_s, max_line_bytes: @max_line_bytes))
    end

    def <<(data)
      write(data)
      self
    end

    def method_missing(method_name, ...)
      @io.public_send(method_name, ...)
    end

    def respond_to_missing?(method_name, include_private = false)
      @io.respond_to?(method_name, include_private) || super
    end
  end
end
