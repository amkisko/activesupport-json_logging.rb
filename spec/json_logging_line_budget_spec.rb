require "spec_helper"
require "stringio"

RSpec.describe JsonLogging::LineBudget do
  around do |example|
    previous = JsonLogging.max_line_bytes
    example.run
  ensure
    JsonLogging.max_line_bytes = previous
  end

  def parse_line(io)
    io.rewind
    line = io.gets
    expect(line).not_to be_nil
    expect(line).to end_with("\n")
    JSON.parse(line)
  end

  def line_bytes(io)
    io.rewind
    line = io.gets
    line.chomp.bytesize
  end

  describe "JsonLogging.max_line_bytes" do
    it "defaults to nil" do
      expect(JsonLogging.max_line_bytes).to be_nil
    end

    it "accepts a positive integer" do
      JsonLogging.max_line_bytes = 9_500
      expect(JsonLogging.max_line_bytes).to eq(9_500)
    end

    it "rejects zero and negative values", :aggregate_failures do
      expect { JsonLogging.max_line_bytes = 0 }.to raise_error(ArgumentError)
      expect { JsonLogging.max_line_bytes = -1 }.to raise_error(ArgumentError)
    end
  end

  describe "logger emit path" do
    it "does not cap when max_line_bytes is unset", :aggregate_failures do
      io = StringIO.new
      logger = JsonLogging.logger(io)
      message = "a" * 2_000
      logger.info(message)

      payload = parse_line(io)
      expect(payload["message"]).to eq(message)
      expect(payload).not_to have_key("truncated")
    end

    it "shrinks an over-budget ASCII line and sets truncated", :aggregate_failures do
      io = StringIO.new
      logger = JsonLogging.logger(io, max_line_bytes: 400)
      logger.info("a" * 2_000)

      payload = parse_line(io)
      expect(line_bytes(io)).to be <= 400
      expect(payload["truncated"]).to be(true)
      expect(payload["message"]).to include("...[truncated]")
      expect(payload["severity"]).to eq("INFO")
      expect(payload).to have_key("timestamp")
    end

    it "shrinks UTF-8 payloads where character limits alone would still overflow", :aggregate_failures do
      io = StringIO.new
      JsonLogging.max_line_bytes = 300
      logger = JsonLogging.logger(io)
      # "ä" is two UTF-8 bytes; many chars stay under MAX_STRING_LENGTH but explode in bytes
      logger.info({"event" => "utf8", "body" => "ä" * 400})

      payload = parse_line(io)
      expect(line_bytes(io)).to be <= 300
      expect(payload["truncated"]).to be(true)
      expect(payload["body"]).to include("...[truncated]")
    end

    it "lets a logger disable capping when the process default is set", :aggregate_failures do
      JsonLogging.max_line_bytes = 200
      io = StringIO.new
      logger = JsonLogging.logger(io)
      logger.max_line_bytes = nil
      logger.info("b" * 1_000)

      payload = parse_line(io)
      expect(payload["message"]).to eq("b" * 1_000)
      expect(payload).not_to have_key("truncated")
      expect(line_bytes(io)).to be > 200
    end
  end

  describe "LineEncoder" do
    it "applies the budget on to_json_line", :aggregate_failures do
      line = JsonLogging::LineEncoder.to_json_line(
        {"message" => "c" * 5_000, "severity" => "INFO", "timestamp" => "2026-01-01T00:00:00.000000Z"},
        max_line_bytes: 250
      )

      expect(line.chomp.bytesize).to be <= 250
      payload = JSON.parse(line)
      expect(payload["truncated"]).to be(true)
      expect(payload["severity"]).to eq("INFO")
    end
  end

  describe "JsonLogging.line_capped" do
    it "caps complete JSON lines written to the device", :aggregate_failures do
      io = StringIO.new
      capped = JsonLogging.line_capped(io, 180)
      raw = {"message" => "d" * 2_000, "severity" => "WARN"}.to_json + "\n"
      capped.write(raw)

      expect(line_bytes(io)).to be <= 180
      payload = parse_line(io)
      expect(payload["truncated"]).to be(true)
      expect(payload["severity"]).to eq("WARN")
    end
  end

  describe "EventSubscriber" do
    before do
      skip "ActiveSupport::EventReporter requires Rails 8.1+" unless defined?(ActiveSupport::EventReporter)
    end

    it "caps event lines through the encode path", :aggregate_failures do
      io = StringIO.new
      JsonLogging.max_line_bytes = 350
      subscriber = JsonLogging::EventSubscriber.new(io: io)
      subscriber.emit(
        name: "big.event",
        payload: {blob: "e" * 3_000},
        tags: {},
        context: {},
        timestamp: 1
      )

      expect(line_bytes(io)).to be <= 350
      payload = parse_line(io)
      expect(payload["truncated"]).to be(true)
      expect(payload["name"]).to eq("big.event")
    end
  end
end
