# frozen_string_literal: true

require "test_helper"
require "yaml"

# The plugin's own helpers: which games it offers, what it calls them and
# how it runs dfrotz. These run where Frotz isn't installed too.
class FrotzTest < Minitest::Test
  def test_the_shipped_games_in_file_order
    assert_equal(%w[advent.z5 balances.z5 lobby.z5 toyshop.z5 zork1.z3 zork2.z3 zork3.z3],
                 games.map { |game| File.basename(game) })
  end

  # #17: a menu entry's own game.
  def test_a_game_asked_for_by_name_is_the_only_one_offered
    assert_equal(["zork1.z3"], games_named("zork1").map { |game| File.basename(game) })
  end

  def test_no_name_or_one_no_game_has_offers_them_all
    [nil, "zork9", "../games/zork1", "zork1.z3", ""].each { |name| assert_equal games, games_named(name) }
  end

  def test_every_shipped_game_has_an_entry_the_menu_doesnt_list
    entries = YAML.load_file(File.expand_path("../frotz/plugin.yml", __dir__))["entries"]
    list = entries.delete("main")

    assert_equal(games.map { |game| [File.basename(game, ".*"), title(game).sub(/:.*/, "")] },
                 entries.map { |name, entry| [name, entry["title"]] })
    entries.each do |name, entry|
      assert_equal [[name], false, "main", ["menu"]], entry.values_at("args", "listed", "counts_as", "use")
    end
    refute list.key?("listed")
  end

  # ringmail#146: story files outside the checkout.
  def test_the_sysops_folder_adds_games_and_replaces_a_shipped_one
    own_folder("anchor.z8", "zork1.z5", "notes.txt") do |dir|
      assert_equal(%w[advent.z5 anchor.z8 balances.z5 lobby.z5 toyshop.z5 zork1.z5 zork2.z3 zork3.z3],
                   games(dir).map { |game| File.basename(game) })
      assert_equal [File.join(dir, "zork1.z5")], games_named("zork1", games(dir))
    end
  end

  def test_the_sysops_folder_comes_from_the_command_beside_an_entrys_game
    assert_equal [File.join(Dir.home, "games"), "zork1"], asked_for(["--games", "~/games", "zork1"], log)
    assert_equal [nil, nil], asked_for([], log)
    assert_empty log.lines
  end

  # A mistake in the sysop's args: never costs the shipped games.
  def test_a_mistake_in_the_option_is_logged_and_an_entrys_game_still_opens
    assert_equal [nil, "zork1"], asked_for(["--gmaes", "~/games", "zork1"], log)
    assert_equal [nil, "--games"], asked_for(["--games"], log)
    assert_equal games, games_named("--games")
    assert_equal ["args: in ringmail.yml can't be used (invalid option: --gmaes): no games but the shipped ones",
                  "args: in ringmail.yml can't be used (missing argument: --games): no games but the shipped ones"],
                 log.lines
  end

  def test_a_folder_that_isnt_there_leaves_the_shipped_games_and_says_so_in_the_log
    assert_equal games, games_or_log("/no/such/folder", log)
    assert_match(%r{\Ano games from --games /no/such/folder: No such file or directory}, log.lines.join("\n"))
  end

  # A folder in a file's place stands for one Ringmail's account can't
  # read, as the tests may run as root, who can read them all.
  def test_a_file_that_cant_be_read_costs_only_itself
    own_folder("anchor.z8", "curses.z5") do |dir|
      %w[anchor.txt anchor.help jigsaw.z8].each { |name| Dir.mkdir(File.join(dir, name)) }
      found = games_or_log(dir, log)

      assert_equal(%w[anchor.z8 curses.z5], (found - games).map { |game| File.basename(game) })
      assert_equal ["Anchor", ""], [title(found[1]), note(found[1])]
      assert_equal %w[anchor.help anchor.txt jigsaw.z8].map { |name| "can't read #{dir}/#{name}: passed over" },
                   log.lines.sort
    end
  end

  # As an old archive may unpack it. Not every system can hold such a name.
  def test_a_name_that_isnt_utf_8_costs_only_that_file
    Dir.mktmpdir do |dir|
      FileUtils.touch(File.join(dir, "a.z8"))
      ["caf\xE9.txt", "caf\xE9.z5"].each { |name| FileUtils.touch(File.join(dir, name)) }

      assert_equal [File.join(dir, "a.z8")], games_or_log(dir, log) - games
      assert_empty games - games_or_log(dir, log)
      assert_equal ["the name of #{dir}/caf?.txt isn't UTF-8: passed over",
                    "the name of #{dir}/caf?.z5 isn't UTF-8: passed over"], log.lines.uniq.sort
    rescue Errno::EILSEQ
      skip "this disk takes only UTF-8 names"
    end
  end

  def test_the_hidden_files_a_mac_leaves_are_no_games
    own_folder("anchor.z8", "._anchor.z8") { |dir| assert_equal games.size + 1, games(dir).size }
  end

  def test_a_note_in_another_character_set_still_shows
    own_folder("anchor.z8") do |dir|
      File.binwrite(File.join(dir, "anchor.txt"), "Caf\x82\nBy Ren\x82\n")
      game = File.join(dir, "anchor.z8")

      assert_equal ["Caf?", "By Ren?"], [title(game), note(game)]
    end
  end

  # Stands for Ringmail, keeping what's logged.
  def log = @log ||= Struct.new(:lines) { def write_log(line) = lines << line }.new([])

  def own_folder(*files)
    Dir.mktmpdir do |dir|
      files.each { |file| File.write(File.join(dir, file), "") }
      yield dir
    end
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
    output = typing("\r") { game = Picker.new(nil).choose(["/g/zork1.z3"]) }

    assert_equal "/g/zork1.z3", game
    assert output.end_with?("\e[2J\e[H")
  end

  # ringmail#539: the page before a game.
  def test_q_on_the_page_before_a_game_goes_back
    typing("q") { assert_nil Picker.new(nil).choose(["/g/zork1.z3"]) }
    typing("x\e") { refute_predicate BeforeYouPlay.new("/g/zork1.z3", "ctrl-x"), :play? } # x does nothing
  end

  def test_the_page_before_a_game_says_how_to_save_and_leave
    text = page_text("/g/zork1.z3", 80)

    assert_includes text, "SAVE keeps your place"
    assert_includes text, "So does CTRL+X then Q, at once, but it doesn't save."
  end

  def test_the_page_before_a_game_has_the_sysops_note
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "map.txt"), "Map\n\nThis game draws a map,\nwhich can't show here.\n\nSorry!\n")

      assert_match(/This game draws a map, which can't show here\..*Sorry!/, page_text(File.join(dir, "map.z5"), 80))
    end
    games.each { |game| assert_empty note(game) }
  end

  # ringmail#1217: a note wrapped by hand has its lines laid out again.
  def test_a_note_wrapped_by_hand_is_wrapped_for_the_screen
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "map.txt"), "Map\nThis game draws a map at the top of the\n" \
                                            "screen, which plain text cannot show\nhere.\n\nSorry!\n")
      lines = page(File.join(dir, "map.z5"), 40).lines.grep(String)

      assert_equal ["This game draws a map at the top of", "the screen, which plain text cannot", "show here.", "",
                    "Sorry!", ""], lines[lines.index { |line| line.start_with?("This game") }, 6]
    end
  end

  def test_the_page_before_a_game_fits_the_narrowest_screen
    page("/g/zork1.z3", 22).lines.grep(String).each { |line| assert_operator line.length, :<=, 18 }
  end

  def page(game, width) = BeforeYouPlay.new(game, "ctrl-x").tap { |page| page.instance_variable_set(:@width, width) }

  def page_text(game, width) = page(game, width).lines.grep(String).join(" ")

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

  # Help that's asked for with ? or help, and counts how often it's shown.
  class CountedHelp < CommandHelp
    attr_reader :shown

    def show = @shown = @shown.to_i + 1
  end

  # +typed+ sent to a stand-in game that says back each line it gets;
  # what the caller saw.
  def relay(typed, help, prompt: ">")
    echo = "printf '#{prompt}'; while read -r line; do echo \"got $line\"; printf '#{prompt}'; done"
    output = StringIO.new
    Dir.mktmpdir do |dir|
      Relay.new(40, help:).run(["sh", "-c", echo], chdir: dir, input: StringIO.new(typed), output:)
    end
    output.string
  end

  def test_a_question_mark_shows_the_commands_and_never_reaches_the_game
    help = CountedHelp.new("/g/other.z5")

    assert_equal ">\n>got look\n>", relay("?\nlook\n", help)
    assert_equal 1, help.shown
  end

  # Such as the file name a saved game asks for.
  def test_a_question_mark_away_from_the_games_prompt_goes_to_the_game
    help = CountedHelp.new("/g/other.z5")

    assert_equal "Name: got ?\nName: ", relay("?\n", help, prompt: "Name: ")
    assert_nil help.shown
  end

  def test_help_opens_the_commands_unless_the_game_has_its_own
    own = games.reject { |game| CommandHelp.new(game).asked?("help\n") }

    assert_equal(%w[advent.z5 toyshop.z5], own.map { |game| File.basename(game) })
    assert(games.all? { |game| CommandHelp.new(game).asked?(" ? \r\n") })
    refute CommandHelp.new("/g/other.z5").asked?("HELP\n"), "nobody has checked whether that game has one"
    assert CommandHelp.new(games.last).asked?("HELP\n")
  end

  def test_the_commands_show_in_a_popover_named_for_the_game
    zork = games.find { |game| File.basename(game) == "zork1.z3" }
    output = popover_shown(zork)

    assert_includes output, "Zork I"
    refute_includes output, "Great Underground"
    assert_match(/RESTORE +load a saved game/, output)
    assert_includes popover_shown("/g/other.z5"), "Most games know these:"
  end

  # What showing +game+'s commands writes, closed with a key.
  def popover_shown(game) = typing(" ") { CommandHelp.new(game).show }

  # What the block writes with +keys+ typed at it.
  def typing(keys, &)
    typed = $stdin
    reader, writer = IO.pipe
    writer.write(keys)
    writer.close # so a screen that waits for more fails rather than hangs
    $stdin = reader
    capture_io(&).first
  ensure
    $stdin = typed
    reader.close
  end

  def test_every_shipped_game_has_commands_that_fit_a_c64_in_one_piece
    games.each do |game|
      lines = File.readlines(game.sub(/\.z\d\z/, ".help"), chomp: true)

      assert_operator lines.map(&:length).max, :<=, RingmailPlugin::Popover.width, game
      assert_operator lines.size, :<=, 18, game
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

  # What a game says to a word it doesn't know: Infocom's, then Inform's.
  UNKNOWN = /don't know the word|no verb in that sentence|not a verb I recogni[sz]e/

  # Each word in capitals in a game's .help file, typed on its own, and
  # the example after "Try:" as it stands.
  def test_the_games_know_every_command_their_help_lists
    games.each do |game|
      text = File.read(game.sub(/\.z\d\z/, ".help"))
      example = text[/^Try: (.+)/, 1]
      [*text.sub(/^Try:.*/, "").scan(/\b[A-Z]+\b/), example].each do |command|
        play(File.basename(game), [command]) do |output|
          refute_match UNKNOWN, output, "#{File.basename(game)}: #{command}"
        end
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
