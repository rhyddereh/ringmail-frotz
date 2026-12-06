# frozen_string_literal: true

require "minitest/autorun"
require "open3"
require "tmpdir"
require "ringmail_plugin"

# Where dfrotz is, as Ringmail would say when it starts the plugin (it
# looks in /usr/games too, where Debian puts it); nil if it isn't
# installed, and the tests that run it skip.
DFROTZ_PATH = ["/usr/games", *ENV.fetch("PATH", "").split(File::PATH_SEPARATOR)]
              .map { |dir| File.join(dir, "dfrotz") }.find { |path| File.executable?(path) }
ENV["RINGMAIL_PROGRAM_DFROTZ"] ||= DFROTZ_PATH.to_s

# The plugin's program, loaded for its helpers (not its main part).
FROTZ = File.expand_path("../frotz/frotz", __dir__)
load FROTZ
