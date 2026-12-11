require "spec_helper"
require "stringio"
require "tmpdir"

RSpec.describe JsonLogging do
  around do |example|
    previous = described_class.max_line_bytes
    example.run
  ensure
    described_class.max_line_bytes = previous
  end

  it "rejects a budget too small for a JSON truncation marker", :aggregate_failures do
    io = StringIO.new
    expect { described_class.max_line_bytes = 17 }.to raise_error(ArgumentError)
    expect { described_class.logger(io, max_line_bytes: 17) }.to raise_error(ArgumentError)
    expect { described_class.line_capped(io, 17) }.to raise_error(ArgumentError)
  end

  it "emits a marked JSON object at the minimum byte limit", :aggregate_failures do
    io = StringIO.new
    described_class.logger(io, max_line_bytes: 18).info("a long message")
    expect(io.string.chomp.bytesize).to eq(18)
    expect(JSON.parse(io.string)).to eq("truncated" => true)
  end

  it "preserves the wrapped logger's budget on direct formatting", :aggregate_failures do
    logger = described_class.logger(StringIO.new, max_line_bytes: 120)
    line = logger.formatter.call("INFO", Time.now, nil, "x" * 300)
    expect(line.chomp.bytesize).to be <= 120
    expect(JSON.parse(line)["truncated"]).to be(true)
  end

  it "preserves an explicit local opt-out on formatter errors", :aggregate_failures do
    described_class.max_line_bytes = 18
    logger = described_class.logger(StringIO.new, max_line_bytes: nil)
    line = logger.formatter.call("INFO", Time.now, nil, {value: Float::NAN})
    expect(JSON.parse(line)).to have_key("formatter_error")
    expect(line.chomp.bytesize).to be > 18
  end

  it "uses a lazily resolved event destination's local budget", :aggregate_failures do
    io = StringIO.new
    logger = described_class.logger(io, max_line_bytes: 120)
    JsonLogging::EventSubscriber.new(logger: -> { logger }).emit(name: "demo.event", payload: {body: "x" * 300})
    expect(io.string.chomp.bytesize).to be <= 120
    expect(JSON.parse(io.string)).to include("name" => "demo.event", "truncated" => true)
  end

  it "honors an event destination's local opt-out", :aggregate_failures do
    described_class.max_line_bytes = 18
    io = StringIO.new
    logger = described_class.logger(io, max_line_bytes: nil)
    JsonLogging::EventSubscriber.new(logger: logger).emit(name: "demo.event", payload: {body: "x" * 300})
    expect(JSON.parse(io.string)).to include("name" => "demo.event", "payload" => {"body" => "x" * 300})
    expect(io.string.chomp.bytesize).to be > 18
  end

  it "writes a valid marked object when an oversized JSON value has no object fields", :aggregate_failures do
    io = StringIO.new
    device = described_class.line_capped(io, 25)
    expect(device << "#{JSON.generate(["x" * 80])}\n").to equal(device)
    expect(device.write(JSON.generate("x" * 80))).to eq(18)
    expect(io.string.lines.map { |line| JSON.parse(line) }).to eq([{"truncated" => true}, {"truncated" => true}])
  end

  it "retains metadata when a fallback message cannot fit", :aggregate_failures do
    io = StringIO.new
    logger = described_class.logger(io, max_line_bytes: 80)
    logger.warn(numbers: Array.new(80, 123_456))
    expect(io.string.chomp.bytesize).to be <= 80
    expect(JSON.parse(io.string)).to include("severity" => "WARN", "timestamp" => kind_of(String), "truncated" => true)
  end

  it "emits a marked object when a JSON line exceeds the parser depth limit" do
    io = StringIO.new
    raw = '{"nested":' + ("[" * 101) + "0" + ("]" * 101) + "}\n"
    described_class.line_capped(io, 25).write(raw)

    expect(JSON.parse(io.string)).to eq("truncated" => true)
  end

  it "validates the byte budget before opening a file destination", :aggregate_failures do
    Dir.mktmpdir do |directory|
      path = File.join(directory, "app.log")
      expect { described_class.logger(path, max_line_bytes: 17) }.to raise_error(ArgumentError)
      expect(File.exist?(path)).to be(false)
    end
  end

  it "keeps a UTF-8 prefix of an opaque line at a partial code point" do
    io = StringIO.new
    described_class.line_capped(io, 19).write(("ä" * 40).b + "\n")
    expect(io.string).to eq(("ä" * 9) + "\n")
  end

  it "retains an escaped string prefix and neighboring fields", :aggregate_failures do
    io = StringIO.new
    value = "ä\\\"" * 5_000
    described_class.line_capped(io, 130).write(JSON.generate("level" => "notice", "message" => value))
    payload = JSON.parse(io.string)
    expect(io.string.bytesize).to be <= 130
    expect(payload).to include("level" => "notice", "truncated" => true)
    expect(payload.fetch("message")).to end_with("...[truncated]")
    prefix = payload.fetch("message").delete_suffix("...[truncated]")
    expect(prefix.bytesize).to be > 20
    expect(value).to start_with(prefix)
  end

  it "keeps valid JSON across UTF-8 and JSON escape boundaries", :aggregate_failures do
    value = "\u0001\\u0000\"ä🍓\n" * 8
    raw = JSON.generate("message" => value)

    (18...raw.bytesize).each do |budget|
      io = StringIO.new
      described_class.line_capped(io, budget).write(raw)
      payload = JSON.parse(io.string)
      expect(io.string.bytesize).to be <= budget
      expect(payload["truncated"]).to be(true)
      if (message = payload["message"])
        expect(value).to start_with(message.delete_suffix("...[truncated]"))
      end
    end
  end

  it "truncates a large structured hash without changing the source", :aggregate_failures do
    io = StringIO.new
    fields = Array.new(80) { |index| ("item#{index} " + ("x" * 280)).freeze }.freeze
    original = {"fields" => fields, "severity" => "user-supplied"}.freeze
    described_class.logger(io, max_line_bytes: 9_500).warn(original)
    payload = JSON.parse(io.string)
    expect(io.string.chomp.bytesize).to be <= 9_500
    expect(payload).to include("severity" => "WARN", "truncated" => true)
    expect(payload.fetch("fields").length).to eq(fields.length)
    expect(fields).to all(end_with("x" * 280))
  end
end
