# frozen_string_literal: true

require "test_helper"

# The plugin's own helpers: which games it offers, what it calls them and
# how it runs dfrotz. These run where Frotz isn't installed too.
class FrotzTest < Minitest::Test
  def test_the_shipped_games_in_file_order
    assert_equal(%w[lobby.z5 zork1.z3 zork2.z3 zork3.z3], games.map { |game| File.basename(game) })
  end

  def test_a_games_title_is_the_first_line_of_its_note
    assert_equal(["Lobby", "Zork I: The Great Underground Empire", "Zork II: The Wizard of Frobozz",
                  "Zork III: The Dungeon Master"], games.map { |game| title(game) })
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

    assert_equal [DFROTZ, "-q", "-x", "-w", "40", "-m", "-R", "/s/7", "/g/zork1.z3"], command
    assert_equal %w[-h 24], dfrotz_command("/g/zork1.z3", 80, 24, "/s/7")[5, 2]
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

  def test_a_save_lands_in_the_callers_own_folder
    play("zork1.z3", %w[save house quit y]) do |output, saves|
      assert_includes output, "Ok."
      assert_path_exists File.join(saves, "house")
    end
  end
end
