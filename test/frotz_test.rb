# frozen_string_literal: true

require "test_helper"

# The plugin's own helpers: which games it offers, what it calls them and
# how it runs dfrotz. These run where Frotz isn't installed too.
class FrotzTest < Minitest::Test
  def test_the_shipped_games_in_file_order
    assert_equal(%w[advent.z5 balances.z5 lobby.z5 toyshop.z5 zork1.z3 zork2.z3 zork3.z3],
                 games.map { |game| File.basename(game) })
  end

  def test_a_games_title_is_the_first_line_of_its_note
    assert_equal(["Adventure (WIP): Colossal Cave", "Balances (WIP): a spell tale", "Lobby",
                  "The Magic Toyshop (WIP): puzzles", "Zork I: The Great Underground Empire",
                  "Zork II: The Wizard of Frobozz", "Zork III: The Dungeon Master"], games.map { |game| title(game) })
  end

  def test_without_a_note_the_title_keeps_the_file_names_own_capitals
    Dir.mktmpdir do |dir|
      game = File.join(dir, "zork1.z3")
      File.write(File.join(dir, "Zork I.z3"), "")
      File.write(File.join(dir, "zork1.txt"), "\n") # a blank first line counts as no title

      assert_equal "Zork1", title(game)
      assert_equal "Zork I", title(File.join(dir, "Zork I.z3"))
    end
  end

  def test_a_story_starts_on_a_cleared_screen
    game = nil
    output, = capture_io { game = Picker.new(nil).choose(["/g/zork1.z3"]) }

    assert_equal "/g/zork1.z3", game
    assert_equal "\e[2J\e[H", output
  end

  def test_dfrotz_runs_with_x_restricted_to_the_callers_saves
    command = dfrotz_command("/g/zork1.z3", 40, nil, "/s/7")

    assert_equal [DFROTZ, "-q", "-x", "-Z", "0", "-w", "40", "-m", "-R", "/s/7", "/g/zork1.z3"], command
    assert_equal %w[-h 24], dfrotz_command("/g/zork1.z3", 80, 24, "/s/7")[7, 2]
  end

  def test_a_typed_line_too_long_for_the_screen_is_cut_at_a_word
    assert_equal "look\n", fit_typed("look\r\n", 39)
    assert_equal "give gold key to\n", fit_typed("give gold key to demon", 18)
    assert_equal "give gold key to\n", fit_typed("give gold key to demon", 16)
    assert_equal "xyzzyx\n", fit_typed("xyzzyxyzzy", 6)
  end

  # A game that dies by a signal (dfrotz aborting) ends the plugin with
  # exit(false), not a TypeError from exit(nil) on the caller's screen.
  def test_the_relay_says_false_when_the_game_dies_by_a_signal
    Dir.mktmpdir do |dir|
      ended = Relay.new(40).run(["sh", "-c", "kill -ABRT $$"], chdir: dir, input: StringIO.new, output: StringIO.new)

      assert_same false, ended
      assert_same true, Relay.new(40).run(["true"], chdir: dir, input: StringIO.new, output: StringIO.new)
    end
  end

  # The pick list and the "isn't set up" screen both read keys in
  # $stdin.raw, which only io/console adds to IO - checked in a Ruby of
  # its own, as the tests' process may have it already (Ringmail #354).
  def test_the_plugin_brings_io_console_for_its_raw_keys
    check = "load #{FROTZ.dump}; exit($stdin.respond_to?(:raw))"
    _, status = Open3.capture2e({ "RUBYLIB" => $LOAD_PATH.grep(/ringmail/).join(":") },
                                RbConfig.ruby, "-e", check, stdin_data: "")

    assert_predicate status, :success?, "IO#raw is missing once the plugin is loaded: require \"io/console\""
  end
end

# The shipped games in dfrotz, as a caller gets them: 40 columns, a line
# at a time. Skipped where Frotz isn't installed (apt install frotz).
class FrotzGamesTest < Minitest::Test
  def setup
    skip("Frotz isn't installed (apt install frotz)") unless DFROTZ
  end

  def play(name, commands)
    Dir.mktmpdir do |saves|
      game = games.find { |path| File.basename(path) == name }
      output, = Open3.capture2(*dfrotz_command(game, 40, nil, saves), stdin_data: "#{commands.join("\n")}\n")
      yield output, saves
    end
  end

  def assert_fits_40_columns(output)
    long = output.lines.map(&:chomp).reject { |line| line.length <= 40 }

    assert_empty long, "every line fits 40 columns"
    refute_match(/\e|\[MORE\]/, output, "no escape codes, no paging in line mode")
  end

  def test_the_lobby_fits_a_c64s_40_columns
    play("lobby.z5", ["look", "north", "examine guestbook", "quit", "y"]) do |output|
      assert_includes output, "Cables everywhere" # the office
      assert_fits_40_columns(output)
    end
  end

  def test_zork_i_examines_with_x_at_40_columns
    play("zork1.z3", ["x mailbox", "open mailbox", "quit", "y"]) do |output|
      assert_includes output, "West of House"
      assert_includes output, "The small mailbox is closed."
      refute_includes output, "I don't know the word"
      assert_fits_40_columns(output)
    end
  end

  def test_zork_ii_and_iii_start
    { "zork2.z3" => "ZORK II", "zork3.z3" => "ZORK III" }.each do |name, banner|
      play(name, %w[look quit y]) do |output|
        assert_includes output, banner
        assert_fits_40_columns(output)
      end
    end
  end

  def test_adventure_balances_and_the_magic_toyshop_start
    { "advent.z5" => "small brick building", "balances.z5" => "BALANCES|Balances",
      "toyshop.z5" => "Gareth Rees" }.each do |name, text|
      play(name, %w[look quit yes]) do |output|
        assert_match(/#{text}/, output)
        refute_includes output, "Warning:", "#{name}: dfrotz's warnings stay off the screen"
        assert_fits_40_columns(output)
      end
    end
  end

  # dfrotz corrupts its memory on a typed line as wide as the screen and
  # aborts when the game ends; the relay cuts the line short of the edge.
  def test_the_relay_keeps_a_long_typed_line_from_crashing_dfrotz
    Dir.mktmpdir do |saves|
      game = games.find { |path| File.basename(path) == "zork1.z3" }
      input = StringIO.new("#{"take all from the small mailbox " * 2}\nquit\ny\n")
      output = StringIO.new
      ended = Relay.new(40).run(dfrotz_command(game, 40, nil, saves), chdir: saves, input:, output:)

      assert_same true, ended, output.string[-200..]
      assert_includes output.string, "Your score is 0"
    end
  end

  def test_a_save_lands_in_the_callers_own_folder
    play("zork1.z3", %w[save house quit y]) do |output, saves|
      assert_includes output, "Ok."
      assert_path_exists File.join(saves, "house")
    end
  end
end
