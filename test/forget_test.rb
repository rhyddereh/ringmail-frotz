# frozen_string_literal: true

require "test_helper"
require "json"
require "yaml"

# The on_caller_deleted hook (frotz/forget, #9), run as Ringmail runs it.
class ForgetTest < Minitest::Test
  def setup
    @dir = Dir.mktmpdir
    @saves = File.join(@dir, "saves")
    { "7" => "zork1.qzl", "77" => "zork2.qzl" }.each do |account, name|
      FileUtils.mkdir_p(File.join(@saves, account))
      File.write(File.join(@saves, account, name), "saved")
    end
  end

  def teardown = FileUtils.rm_rf(@dir)

  def test_the_deleted_callers_saves_go_and_nobody_elses
    output, status = forget(7)

    assert_predicate status, :success?
    assert_equal "Removed account 7's saved games.\n", output
    assert_equal ["77"], Dir.children(@saves)
    assert_equal ["zork2.qzl"], Dir.children(File.join(@saves, "77"))
  end

  def test_a_caller_who_never_played_is_no_trouble
    output, status = forget(8)

    assert_predicate status, :success?
    assert_equal "Account 8 had no saved games.\n", output
    assert_equal %w[7 77], Dir.children(@saves).sort
  end

  def test_an_id_that_isnt_a_number_removes_nothing
    ["../saves", "", nil, "7/.."].each do |id|
      _output, status = forget(id)

      refute_predicate status, :success?
    end

    assert_equal %w[7 77], Dir.children(@saves).sort
  end

  def test_plugin_yml_names_the_hook
    hook = YAML.safe_load_file(File.expand_path("../frotz/plugin.yml", __dir__))["on_caller_deleted"]

    assert File.executable?(File.expand_path(hook, File.dirname(FROTZ)))
  end

  private

  # Runs the hook for account +id+; returns what it printed and its status.
  def forget(id)
    event = File.join(@dir, "event.json")
    File.write(event, JSON.generate("event" => "on_caller_deleted", "caller" => { "handle" => "pat", "id" => id }))
    Open3.capture2e({ "RINGMAIL_EVENT_FILE" => event, "RINGMAIL_FROTZ_SAVES" => @saves },
                    RbConfig.ruby, File.expand_path("../frotz/forget", __dir__))
  end
end
