require 'json'
require 'date'
require 'fileutils'

module Givn
  # The data/givn_<outlet>_<day>.json files: one day of used codes, as Givn::Website#used_codes lists them.
  module DayCache
    # The saved day as Website#used_codes returns codes (symbol keys, DateTime timestamps), or nil if missing or unreadable
    def self.read(file)
      return nil unless File.exist?(file)
      data = JSON.parse(File.read(file), symbolize_names: true)
      return nil unless data.is_a?(Array)
      data.map { |c| c.merge(timestamp: DateTime.parse(c[:timestamp])) }
    rescue JSON::ParserError, Date::Error
      nil
    end

    # A fetch replaces the saved day only if it has all its codes; the replaced copy moves to history/, and a fetch
    # missing some is kept there instead. Returns the day now saved.
    def self.write(file, codes, now: Time.now)
      saved = read(file)
      if saved
        missing = ids(saved) - ids(codes)
        unless missing.empty?
          File.write(history(file, now, 'fewer'), dump(codes))
          warn "Kept the saved #{File.basename(file)}: the new fetch lacks #{missing.size} of its codes (kept in history/)"
          return saved
        end
        File.rename(file, history(file, File.mtime(file), 'saved')) unless dump(saved) == dump(codes)
      end
      FileUtils.mkdir_p(File.dirname(file))
      tmp = "#{file}.tmp"
      File.write(tmp, dump(codes))
      File.rename(tmp, file)
      codes
    end

    def self.dump(codes)
      codes.map { |c| c.merge(timestamp: c[:timestamp].iso8601) }.to_json
    end

    def self.ids(codes)
      codes.map { |c| "#{c[:timestamp].iso8601}/#{c[:description2]}/#{c[:price]}" }
    end

    def self.history(file, time, kind)
      dir = File.join(File.dirname(file), 'history')
      FileUtils.mkdir_p(dir)
      File.join(dir, File.basename(file, '.json') + ".#{kind}-#{time.utc.strftime('%Y%m%dT%H%M%SZ')}.json")
    end
  end
end
