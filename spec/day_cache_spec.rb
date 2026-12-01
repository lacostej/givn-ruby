require_relative '../lib/givn/day_cache'
require 'tmpdir'

RSpec.describe Givn::DayCache do
  around { |example| Dir.mktmpdir { |dir| @dir = dir; example.run } }

  let(:file) { File.join(@dir, 'data', 'givn_dlc_2026-08-07.json') }
  let(:code) do
    ->(time, price) { { date: '7. Aug 2026', time: time, timestamp: DateTime.parse("7. Aug 2026 #{time}"),
                        description1: "Gavekort Example #{price}kr", description2: 'example-code-0000 ABCD', price: price } }
  end
  let(:one) { [code['12:00', 300.0]] }
  let(:two) { [code['12:00', 300.0], code['19:42', 600.0]] }
  let(:history) { Dir.children(File.join(@dir, 'data', 'history')) }

  it 'saves a day and reads it back as Website#used_codes returns it' do
    expect(described_class.write(file, two)).to eq(two)
    expect(described_class.read(file)).to eq(two)
  end

  it 'replaces a saved day with a fetch that has all its codes, and keeps the replaced copy in history/' do
    described_class.write(file, one)
    expect(described_class.write(file, two)).to eq(two)
    expect(described_class.read(file)).to eq(two)
    expect(history.size).to eq(1)
    expect(history.first).to start_with('givn_dlc_2026-08-07.saved-')
  end

  it 'keeps the saved day when the fetch lacks some of its codes, as a fetch that misses older pages would' do
    described_class.write(file, two)
    expect { expect(described_class.write(file, [])).to eq(two) }.to output(/lacks 2 of its codes/).to_stderr
    expect(described_class.read(file)).to eq(two)
    expect(history.first).to start_with('givn_dlc_2026-08-07.fewer-')
  end

  it 'adds nothing to history for the same fetch' do
    described_class.write(file, two)
    described_class.write(file, two)
    expect(Dir.exist?(File.join(@dir, 'data', 'history'))).to be(false)
  end
end
