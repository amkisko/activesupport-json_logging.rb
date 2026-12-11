# frozen_string_literal: true

require "fiddle" unless defined?(Fiddle)
require "json"
require "stringio"

module LineBudgetBenchmark
  BUDGET = 9_500
  METRICS = %i[encode_p95_us write_p95_us].freeze

  class Sink
    attr_reader :bytes, :largest_line, :write_seconds

    def initialize
      @bytes = 0
      @largest_line = 0
    end

    def write(line)
      start = LineBudgetBenchmark.monotonic
      @bytes += line.bytesize
      @largest_line = [@largest_line, line.bytesize - 1].max
      @write_seconds = LineBudgetBenchmark.monotonic - start
      line.bytesize
    end

    def close
    end
  end

  module_function

  def monotonic
    Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end

  def p95(values)
    values.sort.fetch((values.length * 0.95).ceil - 1)
  end

  def stage_metrics(encode, write)
    METRICS.zip([encode, write].map { |values| (p95(values) * 1_000_000).round(2) }).to_h
  end

  def peak_rss_bytes
    # The 64-bit Darwin and Linux rusage layouts start with two timevals.
    raise "unsupported rusage layout" unless Fiddle::SIZEOF_LONG == 8 && /darwin|linux/.match?(RUBY_PLATFORM)

    getrusage = Fiddle::Function.new(
      Fiddle::Handle::DEFAULT["getrusage"], [Fiddle::TYPE_INT, Fiddle::TYPE_VOIDP], Fiddle::TYPE_INT
    )
    usage = Fiddle::Pointer.malloc(18 * Fiddle::SIZEOF_LONG, Fiddle::RUBY_FREE)
    raise "getrusage failed" unless getrusage.call(0, usage).zero?

    peak = usage[4 * Fiddle::SIZEOF_LONG, Fiddle::SIZEOF_LONG].unpack1("l!")
    RUBY_PLATFORM.include?("darwin") ? peak : peak * 1_024
  end

  def operation(scenario, sink)
    case scenario
    when "simple"
      logger = JsonLogging.logger(sink)
      -> { logger.info("fixture message") }
    when "structured", "wide"
      logger = if scenario == "wide"
        JsonLogging.logger(sink, max_line_bytes: BUDGET)
      else
        JsonLogging.logger(sink)
      end
      payload = {"fields" => Array.new(80) { |index| "item#{index} " + ("x" * ((scenario == "wide") ? 280 : 30)) }}
      -> { logger.info(payload) }
    when "escaped", "fallback", "plain"
      device = JsonLogging.line_capped(sink, BUDGET)
      line = case scenario
      when "escaped"
        JSON.generate("severity" => "INFO", "message" => ("ä\\\"" * 5_000))
      when "fallback"
        JSON.generate("severity" => "INFO", "rows" => Array.new(1_500, 123_456), "message" => ("x" * 300))
      else
        "ä" * 20_000
      end
      line += "\n"
      -> { device.write(line) }
    else
      raise ArgumentError, "unknown scenario #{scenario.inspect}"
    end
  end

  def run(scenario, iterations)
    require "json_logging"

    warmup_sink = Sink.new
    warmup = operation(scenario, warmup_sink)
    100.times { warmup.call }
    GC.start

    puts JSON.generate(measure(scenario, iterations).merge(scenario: scenario, iterations: iterations))
  end

  def measure(scenario, iterations)
    sink = Sink.new
    call = operation(scenario, sink)
    encode = Array.new(iterations)
    write = Array.new(iterations)
    process_start = Process.times
    wall_start = monotonic
    measure_stages(call, sink, encode, write)
    wall_ms = (monotonic - wall_start) * 1_000
    process_end = Process.times
    cpu_ms = (process_end.utime - process_start.utime + process_end.stime - process_start.stime) * 1_000
    raise "stage samples exceed measured wall time" if encode.sum + write.sum > wall_ms / 1_000

    stage_metrics(encode, write).merge(
      cpu_ms: cpu_ms.round(2), wall_ms: wall_ms.round(2), peak_rss_bytes: peak_rss_bytes,
      storage_bytes: sink.bytes, largest_line_bytes: sink.largest_line
    )
  end

  def measure_stages(call, sink, encode, write)
    encode.each_index do |index|
      start = monotonic
      call.call
      write[index] = sink.write_seconds
      encode[index] = monotonic - start - write[index]
    end
  end

  def self_test
    stages = stage_metrics((1..20).map { |i| i / 1_000_000.0 }, (21..40).map { |i| i / 1_000_000.0 })
    raise "stage fixture mismatch" unless stages == {encode_p95_us: 19, write_p95_us: 39}

    before = peak_rss_bytes
    bytes = "x" * (32 * 1_024 * 1_024)
    bytes.setbyte(-1, 0)
    after = peak_rss_bytes
    raise "RSS fixture mismatch" unless after - before >= bytes.bytesize / 2

    puts JSON.generate(stages.merge(peak_rss_delta_bytes: after - before))
  end
end

if ARGV == ["--self-test"]
  LineBudgetBenchmark.self_test
else
  scenario, count = ARGV
  LineBudgetBenchmark.run(scenario, Integer(count))
end
