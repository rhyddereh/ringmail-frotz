# Interactive fiction for Ringmail

A [Ringmail](https://github.com/rhyddereh/ringmail) plugin that plays
Infocom-style text adventures (Z-machine story files) in
[Frotz](https://davidgriffith.gitlab.io/frotz/)'s plain-text interpreter,
dfrotz. Every caller can play: it works a line at a time, so line mode,
a teletype and a C64's 40 columns all get the whole game. Saved games
are kept per account.

It used to ship inside Ringmail as an example (`examples/plugins/frotz`)
and moved here so game files stay out of Ringmail's own history.

## Games

| Game | File | From |
|---|---|---|
| Zork I: The Great Underground Empire | `zork1.z3` | Infocom; MIT License, Microsoft, 2025 |
| Zork II: The Wizard of Frobozz | `zork2.z3` | Infocom; MIT License, Microsoft, 2025 |
| Zork III: The Dungeon Master | `zork3.z3` | Infocom; MIT License, Microsoft, 2025 |
| Adventure (Colossal Cave) | `advent.z5` | Will Crowther and Don Woods; Graham Nelson's Inform version, free to share at no profit |
| Balances | `balances.z5` | Graham Nelson, free to share at no profit |
| The Magic Toyshop | `toyshop.z5` | Gareth Rees, 1995; GPL 2 or later (`toyshop.inf` is its source) |
| The Lobby | `lobby.z5` | Written for Ringmail; copy it freely (`lobby.inf` is its source) |

Microsoft released Zork I, II and III under the MIT License on
2025-11-20, in [historicalsource/zork1](https://github.com/historicalsource/zork1),
[zork2](https://github.com/historicalsource/zork2) and
[zork3](https://github.com/historicalsource/zork3). The story files here
are the ones in each repository's `COMPILED/` folder: Infocom's last
development builds, not the releases that were sold, so a rare bug is
possible. [frotz/games/zork-LICENSE.txt](frotz/games/zork-LICENSE.txt)
has the license text and the exact commits they came from. The license
doesn't cover trademarks, box art, manuals or feelies, so none are here.

Adventure and Balances are example games of Inform, shared under the
terms in its manual
([advent-balances-LICENSE.txt](frotz/games/advent-balances-LICENSE.txt)):
unchanged, with their copyright messages, and with no profit involved. A
BBS that charges its callers should take those two out.
[toyshop-LICENSE.txt](frotz/games/toyshop-LICENSE.txt) has The Magic
Toyshop's license. All three are the Interactive Fiction Archive's files.

With more than one game, callers pick from a list. A game's name on the
list is the first line of `games/<name>.txt` beside it when there is
one, else its file name.

dfrotz shows no status line, so the score and moves never sit at the top
of the screen; `score` tells you. `x`, `g` and `z` (examine, again,
wait) work in the Zorks too: the plugin runs dfrotz with `-x`.

Before a game starts, a page says how to talk to it, that `save` and
`restore` keep a place between calls, and that the stop key leaves
without saving. RETURN plays; Q goes back to the list.

`?` at a game's prompt opens that game's commands in a popover over the
story - how to save, restore and quit, and its common words - and costs
no move. So does `help`, in a game with no HELP of its own.

### On the main menu by name

The plugin has one line on the menu, "Interactive fiction", but each game
that comes with it can be opened by name too. The menu's search (`/`)
finds them, and a sysop can put one on the main menu's Play now, in
`menu.yml`:

```yaml
recommended: [frotz:zork1]
```

The names are `advent`, `balances`, `lobby`, `toyshop`, `zork1`, `zork2`
and `zork3`. Opened that way, a game still has its page first and the same
saved games, and leaving it goes back to the BBS's menu, not to the list.
If its story file is gone, the list opens instead.

## Install it on a BBS

It needs a Ringmail with plugin protocol 0.99.7 or later: update Ringmail
first.

1. Install Frotz: `sudo apt install frotz`. Until dfrotz is installed,
   Ringmail leaves the plugin out of the menu and tells the sysop why.
2. As the account Ringmail runs as, clone this repository into that
   account's home and link its `frotz` folder into Ringmail's plugins
   directory (`plugins_dir` in its settings) under the name `frotz`, so
   `git pull` here updates it:
   `ln -s ~/ringmail-frotz/frotz ~/plugins/frotz`. Saved games are
   written inside the checkout (`frotz/saves/`), so it must belong to,
   and be writable by, that account.
3. If the BBS ran the old example (`examples/plugins/frotz` in
   Ringmail), move its saved games across, or callers lose them and
   backups stop covering them:
   `mv ~/ringmail/examples/plugins/frotz/saves ~/ringmail-frotz/frotz/`.
   Restoring a backup taken while the example was in use does the same,
   since the plugin's id is the same.
4. Restart Ringmail.

The folder's name, `frotz`, is the plugin's id. On a Ringmail that
still has the old example, this plugin replaces it (the sysop's own
plugin wins over an example of the same name), so installing it before
updating Ringmail keeps the games on the menu throughout.

### Add your own games

Put their story files (`.z3`, `.z4`, `.z5` or `.z8`) in a folder of your
own outside this checkout, one the account Ringmail runs as can read, and
name it in Ringmail's `ringmail.yml`:

```yaml
plugins:
  frotz:
    args: --games ~/frotz-games
```

Restart Ringmail, and callers find them on the list with the games that
come with the plugin. That needs a Ringmail with plugin protocol 0.99.9
or later: an older one won't start with `plugins:` in its settings. A
file you add to the folder after that is on the list the next time
someone opens it.

- Offer only games you may share: the
  [Interactive Fiction Archive](https://www.ifarchive.org/) has many free
  ones.
- A game with the same name as one that comes with the plugin takes its
  place: your `zork1.z5` is played instead of the `zork1.z3` here.
- If you've been putting games in `frotz/games/`, move them out to your
  folder, with their `.txt` and `.help` files. Saved games aren't touched.
- Ringmail's backups don't hold your folder, only callers' saved games:
  keep a copy of it yourself.
- What can't be read - the folder, or a file in it - is passed over, and
  Ringmail's log says so. Callers always get the games that come with the
  plugin.

Give each game a `.txt` beside it whose first line is its name on the list.
Anything after that line is a note for callers, shown on the page before
the game (a blank line starts a new paragraph): say so there if a game
needs a status line or a map at the top of the screen, which dfrotz
doesn't show.

Only the games that come with the plugin can be opened by name (above):
yours are on its list.

What `?` shows for a game is `<name>.help` beside it: plain text,
at most 34 columns and 18 lines so a C64 shows it in one piece, with the
game's words in capitals. List HELP at the start of a line if the game
has its own, and `help` then goes to the game. A game without the file
gets a short list of words nearly every game knows.

## Working on it

```sh
bundle install
bundle exec rake    # tests and RuboCop
```

The tests use a Ringmail checkout beside this one (or `RINGMAIL_LIB` set
to its `lib/`); the ones that play the games skip where Frotz isn't
installed. See [AGENTS.md](AGENTS.md) for the conventions.

`bundle exec rake playthrough` plays Zork I, II and III, Adventure and
Balances to the end at 40 columns through the plugin's relay (so long commands are cut, as a
caller's are), saving partway and restoring on a second call, from the
walkthroughs in [Jericho](https://github.com/microsoft/jericho)
(Microsoft Research, GPL v2; adapted from J. Gunness's solutions on the
[IF Archive](https://www.ifarchive.org/)). They aren't ours to ship, so
it fetches them into `tmp/` each time and needs the network; it isn't
part of `rake`.

## Design

Decided by rhyddereh; each line says why where it isn't obvious.

- Its own repository, moved out of Ringmail with Zork I-III added here
  rather than in Ringmail first (rhyddereh, 2026-12-06): story files
  committed to Ringmail would stay in its history for good.
- The Zorks ship as Infocom's compiled files from Microsoft's
  repositories, not built from the source: they play, and building with
  ZILF is the fallback if a bug turns up.
- "(WIP)" marks a game rhyddereh hasn't tried and passed yet, and comes
  off when he has. It goes straight after the game's short name ("Zork I
  (WIP): ...") so it still shows when a 40-column list cuts the rest.
  Zork I-III passed on 2026-12-07.
- Games join only with terms that say they may be shared, from the game
  or its author, not just because they're free to download: so
  Adventure, Balances and The Magic Toyshop (2026-12-22), and not some
  better-known ones whose terms we couldn't find. All Things Devours is
  in the public domain but left out: it's a race against a clock that
  only its status line shows, and dfrotz shows none.
- A story starts on a cleared screen, not under the menu or the pick
  list (rhyddereh, 2026-12-07).
- The plugin stands between the caller and dfrotz and cuts a typed line
  short of the screen's edge, at a word (rhyddereh, 2026-12-07): dfrotz
  2.54 and 2.55 corrupt their memory on a line as wide as the screen and
  abort when the game ends. Zork takes a long command as several short
  ones, so nothing needs the full line. Staying on the packaged dfrotz
  keeps installing to one apt command.
- A page before each game says how to save and leave (ringmail#539):
  someone new to text adventures found out that the stop key doesn't
  save by losing their game. It shows every time, not only the first:
  it's one key, and callers come back to a game weeks later. The game's
  own commands stay on `?`.
- `?` opens a game's commands, asked for by rhyddereh (2026-12-22). It's
  a typed line, not a key of its own, because the caller types whole
  lines to dfrotz, on every kind of terminal. Each game has its own
  list, as they differ (the Zorks don't know UNDO), and the tests type
  every word on it to that game. The lists leave out words that give a
  puzzle away.
- A caller's saved games go when a sysop deletes their account
  (`frotz/forget`, the `on_caller_deleted` hook), as everything else
  Ringmail keeps for them does (#9). Folders of callers deleted before
  the plugin had the hook stay in `frotz/saves/`, named by account
  number, for the sysop to remove.
- A sysop's own games live in a folder of theirs, named with `--games` in
  `ringmail.yml` (ringmail#146), not in this checkout, where an update or
  a fresh clone could get in their way. They're offered beside the
  shipped ones, not in place of them, so new games that come with an
  update still show; one of the same name wins, as the sysop put it there
  on purpose.
- No top-ten list: each game keeps its own score, which no list could
  compare.
- Each shipped game has a menu entry of its own that the menu doesn't
  list (#17), so that Zork can go on Play now (rhyddereh, 2026-12-26) and
  the search finds the games by name. Leaving one goes back to the menu
  the caller came from. Runs all count as Interactive fiction's.

## License

The plugin is under the
[GNU Affero General Public License v3.0](LICENSE).
Running it as it comes needs nothing from you. If you change it and run
it for your callers, make your changed code available to them - a public
repository on GitHub is fine - and let callers find the link (a pinned
post on your boards will do). That's a summary, not legal advice.

The games are their authors', each under its own license, named above
and beside it in `frotz/games/`.

Ringmail's
[CONTRIBUTING.md](https://github.com/rhyddereh/ringmail/blob/main/CONTRIBUTING.md)
says how to send a change.
