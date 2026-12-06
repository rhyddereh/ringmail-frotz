# Working on the interactive fiction plugin

Conventions for anyone changing this code - people and coding agents alike.

- It follows Ringmail's conventions (its `AGENTS.md`) where they fit:
  Ruby 3.3, double quotes, frozen string literals, plain writing, no
  automatic fixers (`rubocop -a`), and a reason next to every change to
  RuboCop's settings.
- Screens and docs use the words in Ringmail's glossary
  (`docs/glossary.md` in Ringmail): "caller", not "user"; "logon", not
  "login"; "message" means mail only.
- Comments follow Ringmail's rule: comment the why and the surprising,
  and don't restate the code. A class or module gets a line or two on
  what it's for.
- rhyddereh makes the design decisions. The README's "Design" section
  has them and why; change it in the same commit when a decision
  changes, and don't settle an open question in code without asking.
- Every game works a line at a time: a 40-column C64, line mode and a
  teletype all play it.
- Story files only when they may be shared, each credited in the README
  with its license beside it in `frotz/games/`.
- Only Ruby's standard library and Ringmail's plugin helper, which
  Ringmail gives every plugin on its RUBYLIB. Don't name the helper's
  gem in the Gemfile while Ringmail's repository is private. The tests
  use a Ringmail checkout beside this one (or `RINGMAIL_LIB` set to its
  `lib/`).
- Anything the plugin needs from Ringmail's core goes through an issue
  on Ringmail, not a workaround here.
- Run `bundle exec rake` (tests and RuboCop) before pushing, and add a
  test with every fix and feature.
- Base work on `main` and open a pull request; never squash.
