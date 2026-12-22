# frozen_string_literal: true

require "test_helper"

# Plays the Zorks, Adventure and Balances to the end in dfrotz, as a caller would through
# the plugin (40 columns, a line at a time), from a published walkthrough -
# saving partway, hanging up, and restoring on a second call. It needs
# the walkthroughs, which aren't ours to ship, so it runs only on request:
# `rake playthrough` fetches them and runs it.
class PlaythroughTest < Minitest::Test
  # For each game: dfrotz's random seeds for the two calls, fixed so the
  # fights, the thief and the Wizard go the same way each time (a saved
  # game doesn't keep the random state, so the second call needs a seed
  # that suits the rest of the walkthrough); how many commands to play
  # before saving and hanging up; and what the end says (whatever the
  # wrapping).
  GAMES = {
    "zork1" => { seeds: [12, 12], save_after: 300,
                 ending: ["You have mastered the first part of the ZORK trilogy",
                          "Your score is 350 (total of 350 points)"] },
    "zork2" => { seeds: [0, 1], save_after: 250,
                 ending: ['The ultimate adventure concludes in "Zork III',
                          "Your score would be 400 (total of 400 points)"] },
    "zork3" => { seeds: [0, 0], save_after: 150,
                 ending: ["completed your quest in ZORK", "Your potential is 7 of a possible 7"] },
    "advent" => { seeds: [1, 1], save_after: 200, ending: ["you scored 350 out of a possible 350"] },
    "balances" => { seeds: [0, 2], save_after: 40, ending: ["scored 50 out of a possible 51"] }
  }.freeze

  def setup
    skip("Frotz isn't installed (apt install frotz)") unless DFROTZ
    skip("Needs the walkthroughs: rake playthrough") unless walkthroughs
  end

  def walkthroughs
    dir = ENV.fetch("RINGMAIL_FROTZ_WALKTHROUGHS", "")
    dir unless dir.empty?
  end

  # One call: dfrotz on +name+ with +seed+ and +commands+ typed, through
  # the plugin's Relay as a caller's lines go; the output back.
  def call(name, seed, commands, saves)
    game = games.find { |path| File.basename(path, ".*") == name }
    command = dfrotz_command(game, 40, nil, saves).insert(1, "-s", seed.to_s)
    output = StringIO.new
    ended = Relay.new(40).run(command, chdir: saves, input: StringIO.new("#{commands.join("\n")}\n"), output:)

    assert_same true, ended, "#{name}: dfrotz ended badly"
    output.string.gsub(/\s+/, " ")
  end

  def play_through(name)
    commands = File.readlines(File.join(walkthroughs, "#{name}.txt"), chomp: true).reject(&:empty?)
    first, rest = commands.partition.with_index { |_, index| index < GAMES.dig(name, :save_after) }
    seeds = GAMES.dig(name, :seeds)
    Dir.mktmpdir do |saves|
      first_call = call(name, seeds.first, [*first, "save", "middle", "quit", "y"], saves)

      # (index rather than refute_includes, whose failure would print the
      # whole game)
      assert_nil first_call.index("You have died"), "#{name}: died before the save"
      assert_path_exists File.join(saves, "middle"), "#{name}: saved on the first call"

      yield call(name, seeds.last, ["restore", "middle", *rest], saves)
    end
  end

  GAMES.each_key do |name|
    define_method(:"test_#{name}_plays_to_the_end_with_a_save_between_calls") do
      play_through(name) do |second_call|
        assert_nil second_call.index("You have died"), "#{name}: died after the restore"
        GAMES.dig(name, :ending).each do |text|
          refute_nil second_call.index(text), "#{name} ends with #{text.inspect}: #{second_call[-300..]}"
        end
      end
    end
  end
end
