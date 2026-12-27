# frozen_string_literal: true

# Tasks:
#
#   rake            run the tests and the style and spelling checks
#   rake test       run the tests
#   rake lint       check style and common mistakes (RuboCop)
#   rake spelling   find British spellings, with Ringmail's check

require "rake/testtask"
require "rubocop/rake_task"

# Ringmail's plugin helper, which Ringmail gives running plugins on their
# RUBYLIB: for the tests, from a Ringmail checkout beside this one, or
# RINGMAIL_LIB.
RINGMAIL_LIB = ENV.fetch("RINGMAIL_LIB") { File.expand_path("../ringmail/lib", __dir__) }
abort "Needs Ringmail's lib/ (a checkout beside this one, or RINGMAIL_LIB)" unless
  File.exist?(File.join(RINGMAIL_LIB, "ringmail_plugin.rb"))

Rake::TestTask.new(:test) do |t|
  t.libs << "test" << RINGMAIL_LIB
  t.test_files = FileList["test/**/*_test.rb"]
  t.warning = false
end

RuboCop::RakeTask.new(:lint)

desc "Find British spellings, with Ringmail's check (deliberate ones: spelling.yml)"
task :spelling do
  require File.expand_path("../tasks/american_spelling", RINGMAIL_LIB)
  abort "Spelling failed." unless AmericanSpelling.passes?(__dir__)
end

task default: %i[test lint spelling]

# Zork I-III, Adventure and Balances played to the end from Jericho's
# walkthroughs (Microsoft Research's text-game toolkit, GPL v2; its own,
# the Zorks' adapted from
# J. Gunness's solutions on the IF Archive). They aren't ours to ship, so
# this fetches them into tmp/walkthroughs/ (ignored by git) and runs
# test/playthrough_test.rb with them - from a pinned commit, so an edit
# there can't break this.
JERICHO_GAMES = "https://raw.githubusercontent.com/microsoft/jericho/23771acdd5e410e1a49382c9421ba0bebde28ca7/jericho/game_info.py"

# Where we play a command differently from Jericho: the Microsoft builds
# we ship are older than the ones Jericho plays, and the plugin cuts a
# line short of a 40-column screen's edge, so long commands go shorter -
# as one command where the game's timing matters (an extra turn lets the
# unicorn or the robot do something else), else as several.
WALKTHROUGH_FIXES = {
  "zork2" => {
    "POINT WAND AT MENHIR" => ["WAVE WAND AT MENHIR"], # this release doesn't know "point"
    "GET TEAPOT, MAT, LETTER OPENER, MATCHBOOK AND PAPER" => ["GET ALL FROM TABLE"],
    "ROBOT, NORTH AND PRESS TRIANGULAR BUTTON" => ["ROBOT, N AND PRESS TRIANGULAR BUTTON"],
    "GIVE GOLD KEY, PORTRAIT AND BILLS TO DEMON" => ["GIVE GOLD KEY AND PORTRAIT TO DEMON", "GIVE BILLS TO DEMON"],
    "GET VIOLIN, NECKLACE, RUBY, ZORKMID, STAMP, CROWN AND DRAGON" => ["GET VIOLIN, NECKLACE AND RUBY",
                                                                       "GET ZORKMID, STAMP, CROWN AND DRAGON"],
    "GIVE VIOLIN, NECKLACE, RUBY, STAMP, ZORKMID, CROWN AND DRAGON TO DEMON" => [
      "GIVE VIOLIN, NECKLACE AND RUBY TO DEMON", "GIVE STAMP, ZORKMID AND CROWN TO DEMON", "GIVE DRAGON TO DEMON"
    ]
  },
  "zork3" => {
    "JUMP LAKE" => ["JUMP INTO LAKE"], # nor "jump" without "into"
    "DUNGEON MASTER, TURN DIAL TO 8 AND PRESS BUTTON" => ["DUNGEON MASTER, TURN DIAL TO 8",
                                                          "DUNGEON MASTER, PRESS BUTTON"]
  }
}.freeze

desc "Fetch the walkthroughs and play each game to the end"
task :playthrough do
  require "open-uri"
  dir = File.expand_path("tmp/walkthroughs", __dir__)
  FileUtils.mkdir_p(dir)
  source = URI.parse(JERICHO_GAMES).open(&:read)
  %w[zork1 zork2 zork3 advent balances].each do |name|
    block = source[/^#{name} = \{.*?^\}/m] or abort "No #{name} in Jericho's game_info.py"
    # (in single or double quotes, by game)
    walk = block[/"walkthrough"\s*:\s*(["'])((?:(?!\1)[^\\]|\\.)*)\1/, 2].gsub('\\"', '"')
    fixes = WALKTHROUGH_FIXES.fetch(name, {})
    commands = walk.split("/").flat_map { |command| fixes.fetch(command, [command]) }
    File.write(File.join(dir, "#{name}.txt"), "#{commands.join("\n")}\n")
  end
  sh({ "RINGMAIL_FROTZ_WALKTHROUGHS" => dir }, RbConfig.ruby, "-Itest", "-I#{RINGMAIL_LIB}", "test/playthrough_test.rb")
end
