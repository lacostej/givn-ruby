require_relative '../lib/givn/website'
require 'tmpdir'

RSpec.describe Givn::Website do
  around { |example| Dir.mktmpdir { |dir| @dir = dir; example.run } }

  def row(date, price)
    "<div><div><div>#{date}</div><div>12:30</div></div>" \
      "<div><div>Gavekort Example #{price}kr</div><div>example-code-0000 ABCD</div></div>" \
      "<div>NOK #{price}.00</div></div>"
  end

  # Rows newest first; the page links sit in a list outside the rows, as on givn.no.
  def page(dates, last:)
    nav = '<li><a href="?page=1">1</a></li>' + (last ? '' : '<li><a href="?page=2">Next</a></li>')
    "<html><body><main><div><div><div>#{dates.map { |d| row(d, 100) }.join}</div></div>" \
      "<ul>#{nav}</ul></div></main></body></html>"
  end

  let(:pages) do
    { 1 => page(['20. Nov 2026', '19. Nov 2026'], last: false),
      2 => page(['10. Oct 2026', '9. Oct 2026'], last: false),
      3 => page(['1. Jan 2026'], last: true) }
  end
  let(:requested) { [] }
  let(:site) { described_class.new }

  before do
    allow_any_instance_of(described_class).to receive(:cookies_filename).and_return(File.join(@dir, 'cookies.yaml'))
    allow(described_class).to receive(:get) do |uri, **|
      n = uri[/page=(\d+)/, 1].to_i
      requested << n
      double(body: pages[[n, pages.keys.max].min], get_fields: nil)
    end
  end

  it 'reads every page, following Next' do
    codes = site.used_codes('example')
    expect(codes.map { |c| c[:timestamp].to_date.to_s }).to eq(%w[2026-11-20 2026-11-19 2026-10-10 2026-10-09 2026-01-01])
    expect(requested).to eq([1, 2, 3])
  end

  it 'stops after the page that reaches codes older than since' do
    codes = site.used_codes('example', since: Date.new(2026, 10, 10))
    expect(codes.map { |c| c[:timestamp].to_date.to_s }).to include('2026-10-10')
    expect(requested).to eq([1, 2])
  end
end
