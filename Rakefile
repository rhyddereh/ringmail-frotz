# frozen_string_literal: true

# Tasks:
#
#   rake        run the tests and the style check
#   rake test   run the tests
#   rake lint   check style and common mistakes (RuboCop)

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

task default: %i[test lint]
