
#! /usr/bin/env ruby
# -*- coding: utf-8 -*-

#
# Convert a .hol file (Outlook holiday file) to an .ics file
# with section name as prefix of event description.
# Busy status:
#   - OOF for all events in the first section
#   - FREE for all events in subsequent sections
#

require "fileutils"
require "date"

PRODID = "-//Hol2Ics//EN"

holFile = ARGV[0]

class HolEvent
  def initialize(line)
    comp = line.strip.split(',')
    @date = Date.parse(comp[-1])
    @summary = comp[0..-2].join(',')
  end

  # Add busy_status to VEVENT
  def toVevent(summaryPrefix, busy_status)
    summary = "#{summaryPrefix}: #{@summary}"
    lendemain = @date + 1
    evtString = sprintf(
      "BEGIN:VEVENT\n" +
      "SUMMARY:%s\n" +
      "DTSTART;VALUE=DATE:%04d%02d%02d\n" +
      "DTEND;VALUE=DATE:%04d%02d%02d\n" +
      "X-MICROSOFT-CDO-BUSYSTATUS:%s\n" +
      "END:VEVENT\n",
      summary,
      @date.year, @date.month, @date.day,
      lendemain.year, lendemain.month, lendemain.day,
      busy_status
    )
    return evtString
  end
end

class HolSection
  attr_accessor :events
  attr_reader :name

  def initialize(name)
    @name = name
    @events = []
  end

  def add(event)
    @events << event
  end
end

class HolFile
  def initialize(io)
    @sections = []
    curSec = nil
    io.each_line { |line|
      line.strip!
      case line
      when /^\[(.*)\]/
        sectionName = $1
        curSec = HolSection.new(sectionName)
        @sections << curSec
      when /^\w*$/
        next
      else
        curSec.add(HolEvent.new(line)) if curSec
      end
    }
  end

  def to_ics
    res = ""
    @sections.each_with_index do |section, idx|
      busy = (idx == 0) ? "OOF" : "FREE"
      section.events.each do |event|
        res << event.toVevent(section.name, busy)
      end
    end
    res
  end
end

#######
# main Prog

holFile = ARGV[0]
icsFileName = File.basename(holFile, ".hol") + ".ics"

holData = nil

File.open(holFile) { |f|
  holData = HolFile.new(f)
}

File.open(icsFileName, "w") { |out|
  out.printf("BEGIN:VCALENDAR\nPRODID:%s\n", PRODID)
  out.printf("%s", holData.to_ics)
  out.printf("END:VCALENDAR\n")
}
