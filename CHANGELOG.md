# Changelog

All notable changes to Avalon Companion are recorded here. One entry per completed
development phase, in the order the plan defines them.

## [1.14.2] — Updates that install, and only for this phone (2026-12-26)

### Fixed

- **The in-app update opens Android's installer again.** The host channel read the APK
  path from a map key while the app sends it as a plain string, so `installApk` always
  received null and the card reported "The update could not be opened. Try the release
  page." The path is now passed through as sent: the first attempt opens Android's
  "install unknown apps" page when permission is missing, and **Open installer** hands
  the downloaded file to the system installer.

### Changed

- **Updates download only the build for this phone.** Releases now ship per-ABI APKs -
  `-arm64-v8a.apk`, `-armeabi-v7a.apk` and `-x86_64.apk` - instead of one universal APK
  holding every architecture. The app reads its own processor from the running process
  and asks GitHub for that split only. A release that carries the older universal APK
  still updates, a missing split falls back to a universal asset, and a split built for
  another processor is never handed to the installer. Android verifies a complete signed
  APK on every update - byte-level patches are not possible for sideloaded builds without
  a signing server - so the saving comes from dropping the two architectures the phone
  does not use, not from patching changed files. Flutter's split version codes are
  **2040** for arm64-v8a, **1040** for armeabi-v7a and **4040** for x86_64 - all
  above 1.14.1's 39 - so Android accepts each split as an update.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 700 tests pass |
| Asset choice | Unit tests pin arm64-v8a / armeabi-v7a / x86_64 selection, universal fallback, and refusal of another processor's split |
| Release APKs | Signed **1.14.2** split per ABI, same certificate as 1.14.1: arm64-v8a versionCode **2040**, 45 077 614 bytes (43.0 MB), SHA-256 `0FC116542BD4C9C928519FA193E5E42C677C7B64946D09BA073DC2650AD3C2C2`; armeabi-v7a versionCode **1040**, 41 307 870 bytes (39.4 MB), SHA-256 `EDC3BD30AECAAD564D83B7934CA6F8DCF6154852DF5914AFCE4216DFE477E1E4`; x86_64 versionCode **4040**, 47 436 908 bytes (45.2 MB), SHA-256 `98F507345436BC7C67588E41C528BB4027F7A83411BF2061AFBABC5237CE6EA5` |
| Device | **Not run**: no phone was attached during this release, so the fixed installer hand-off still needs one tap on a real phone to confirm end to end |

## [1.14.1] — A cleaner Home header (2026-12-26)

### Changed

- **The Home header drops the ring seal.** The `AvalonSeal` emblem was painted inside a
  stretched column, so its outer rings took the full column width instead of the square box
  and overlapped the wordmark. Home now goes straight from its top margin into **AVALON** and
  **COMPANION**, and the unused `avalon_seal.dart` widget is deleted. No other screen, saved
  match or setting changes.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 692 tests pass |
| Home header | Rendered at phone size; wordmark clears the top with no ring or overflow |
| Release APK | Signed **1.14.1+39** (96 163 864 bytes, 91.7 MB); SHA-256 `8AA50426E4D25C25A19CCF3C7E04DE722659D10C83515B4E236C14BE7AEC0EB6` |
| Device | **Not run**: no phone was attached during this release |

## [1.14.0] — Ember Ring opening (2026-12-26)

### Changed

- **Screen 01 is the Ember Ring opening.** The short fade is replaced by the approved
  4.3-second cinematic. Gold embers drift up the dark stage while a ring draws itself around the
  crest, turns, flashes, and opens like an iris onto the Avalon lake. The shield seal, a wide-tracked
  `AVALON`, `COMPANION`, the hairline rule and the tagline settle one after another, then the
  lockup fades and hands the stage to Home at 4.0 seconds. The timeline lives in one set of
  keyframe tracks (`lib/app/splash_painters.dart`) and paints with the existing colour, type and
  spacing tokens, Cinzel and Inter, and `avalon.jpg` — no new assets or dependencies.
- **The opening holds up on every screen and respects reduced motion.** The lockup scales down
  inside the safe margins instead of overflowing a 320 px portrait phone or a short landscape
  screen. With Android's remove-animations setting on, the settled lockup is shown without embers,
  ring or fade for 1.4 seconds and then Home opens directly.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 692 tests pass |
| Opening timeline | Widget tests pin 2.0 s and 3.9 s still on the opening stage and the hand-off to Home at 4.0 s |
| Reduced motion | Settled lockup, still, with the 1.4 s hold and then Home |
| Layout | 320 px portrait and 640 × 360 short landscape render with no overflow |
| Release APK | Signed **1.14.0+38** (96 163 868 bytes, 91.7 MB); SHA-256 `0A28FB193640FC79FC6EC525453DD324E13065D2107EF0DB13EF7B3639976369` |
| Device | **Not run**: no phone was attached during this release. The animation and hand-off are covered by widget tests only |

## [1.13.0] — One app, a quest board, and the full table (2026-12-04)

### Changed

- **The match board is a board, not a dashboard.** The running match now sits on one carved slab:
  five quests as connected board-game spaces along a gold path — numeral, team size, held/lost/in
  play/locked, with the live quest wearing the heavier gold frame — and the five-rejection rail
  forged into the board's foot with a hammer, a marked third seal and the rule in words. The King,
  the proposed team and the live count move to a compact rail beside the board on a tablet and
  beneath it on a phone. A narrow phone turns the quest path down the glass rather than shrinking
  the spaces, so all five quests and rejection markers stay legible. Every value still comes from
  the public snapshot; the deal, roles and votes remain unreadable from the board.
- **The board is back in the companion.** Virtual Avalon is archived; one APK hosts, narrates and
  plays, with the device role chosen in Settings. Two hardware findings from the split are now in
  the host code and pinned by tests: the board re-reads its Wi-Fi address every ten seconds while a
  room is open (the code, the printed address and the QR follow it), and it never advertises a
  cellular interface (`rmnet*`, `ccmni*`, `pdp*`), whose addresses sit behind the carrier's NAT.
- **The roster picker fits a sideways screen.** The editor used to sit in a fixed 460 dp column
  between a title and two stacked buttons, which on a phone held sideways left the roster a
  two-row sliver: the Lady switch and the last characters could not be reached at all. It now
  sizes itself to the screen, keeps the roster in a scrollable window that fills the space left
  over, and puts the two actions on one row when the dialog is wide enough. A widget test pins
  the list height at both a sideways and an upright phone.
- **The phone no longer tells you who you know.** The private card used to end with "You know
  Ana." or "You walk alone. No one is revealed to you."; that line is gone, and `SeatHand` no
  longer carries a list of seats at all. At a real table the night is where eyes open and players
  look at each other, so the app stays out of it: `RoleDeal` is now a plain seat→character map
  with no knowledge rules to get wrong, and the reveal shows only the card.

### Added

- **The app can offer its own next release, and fetch it in the app.** Home and Settings
  carry a quiet "Latest release" card. When the phone is on Wi-Fi the shell checks GitHub
  once for the newest published release; the card's button checks again on any connection.
  A newer release downloads into app storage with a progress bar, hands the APK to
  Android's installer, and keeps the file out of Downloads. Mobile data never carries the
  APK, a release with no asset still opens its page in the browser, and the download is
  deleted on the next cold start. Narrating and solo play still need no network, and Table
  Mode still stays on the table's own Wi-Fi. The privacy note says exactly that.
- **Hold to reveal your card.** The private card now starts face down with the pack's own card
  back, a gold rim and the line "Hold to reveal your character". Holding it for three seconds
  fills a gold ring around the card, lifts and brightens it, then turns it over on a 3D Y-axis
  flip with a short gold flash. The face shows the art, the name, the allegiance and a one-line
  rule, counts three seconds, and turns itself face down again — no button to close it. Releasing
  early cancels and resets the hold; leaving the screen, backgrounding the app or losing the
  pointer hides a revealed card at once. While face down the widget builds no character name,
  blurb or art at all, so a neighbour glancing over sees only the back, and the "look again" tile
  no longer prints the label on the match screen. Eleven widget tests pin the timings, the reset,
  the repeat, the screen change, the lifecycle hide and three screen sizes.
- **The vote and mission cards are the pack's own.** Both cards a phone plays are now dealt face
  down — a purple pouch for the vote, a dagger for the mission — and turn over on a tap with the
  same 3D Y turn as the private card. The vote offers Approve and Reject; the mission offers
  Success, and Fail only to Evil. Faces and backs are the print pack's 750 × 1050 art, re-encoded
  to WebP (about 260 KB for the six), and the choice cards keep the keys the flow tests already
  drive. Four tests pin the face-down deal, the turn, reduced motion and the Good-only Success.
- **The tablet board becomes the whole glass.** Once the cards are out, the join panel — code, QR,
  address and seat list — gives way to the match: five quest emblems on a gold path across the
  centre, the round and its team beside them, a vote track of five rejection slots, and the endgame
  read back quest by quest. A wide screen puts the round to the right of the quests; a narrow one
  stacks it underneath. Nothing on the board reads a hand, a vote or a card: the panel names the
  leader, the team, the quest and the round's status, all from the public snapshot.
- **A new King takes the crown as a table event.** Every time the leadership token moves — the first
  draw, a rejected team, the next quest — the board names the new King across the whole glass in the
  display face, with a gold reveal, the seat and quest they are about to lead, and a Continue button
  that opens team selection. A rejection says why the crown moved. The board brings the announcement
  back into view even if the MC had scrolled to the seats, and on a board held sideways the name and
  Continue share the row so neither is lost under the narrator. The phone header keeps its own "You
  are the King" line, so no player has to ask who leads.
- **The table vote is called out.** When the last phone votes, the board and every phone show TEAM
  APPROVED or TEAM REJECTED in the match colour with the tally. The verdict uses the engine's own
  strict-majority rule, so the glass cannot announce a team the match will then refuse.
- **The narrator keeps its transport under the board.** A dock along the bottom carries the whole
  night — play and pause, previous, next, replay, finish, the line and its position, the language
  switch and the speed and delay sliders — and expands from a single line to a full panel without
  covering a quest. It is the same controller as the solo night screen, so a script loaded once
  plays the same way from either place; playback stays disabled outside the night.
- **A quest board, not a progress bar.** Five emblems on one gold path: blue and gold for a quest
  the table held, red for one it lost, a banner and a halo on the quest under way, and a lock on
  every quest not yet reached. The rulebook team size sits under each emblem, and Quest IV at seven
  or more players says so: **Fails req: 2**.
- **Played quests stay on the board.** Each resolved quest keeps its team — names and seats — so
  "who went on Quest II?" is answered from the board itself. Public state only: no character, role
  or allegiance is stored or shown.
- **A result line.** Three quests one way end the board with GOOD WINS or EVIL WINS, the score, and
  a single burst of sparks. The burst runs once, for under a second, and is skipped under reduced
  motion.
- **The full table.** The tablet starts the match, deals one character to each phone privately, and
  the phones play the whole loop: reveal and confirm a card, take a turn as King, propose a team,
  vote in secret, play a mission card, and make the Assassin's pick. Every transition is validated
  on the board, and each phone follows it without a refresh.
- **A deal that leaves no trace.** The seat→character map lives in the bridge's memory for one
  match. It is never written to disk, a log, a history row or a public frame; the board shows only
  "Cards out" and how many players have seen their card. The privacy test now proves that
  `role_deal.dart` is the only file in `lib/` that can hold that map.
- **The card in your hand.** The private reveal is the print pack's own card art — Merlin, Percival,
  the Servant, the Assassin and the rest — turned face up with a short fade as the phone receives
  it. The images are re-encoded to WebP at the pack's 750 × 1050, so the whole deck costs 736 KB
  instead of 16 MB of PNG. A unit test holds the art to the engine: every character that can be
  dealt has its own file.
- **Votes and cards stay secret.** Votes are revealed together once the last one is in, and a
  mission card is seen only by the seat that played it. A Good player's tampered fail is recorded as
  a success rather than dropped, so a quest cannot stall on a card the rules forbid.
- **Five rejections end the match.** The rejection count rides on the public snapshot, resets on an
  approval, and hands Evil the win at five. Team sizes and Quest IV's two fails come from the
  rulebook table for 5–10 players.
- **The board drives the between-turn steps.** One button per press, labelled by the phase: begin
  the night, end the night, draw the first King, choose the team. The night waits for every card to
  be seen, and a phase the phones own shows their count instead of a button, so the MC cannot press
  through a turn the table is playing. The first King's draw spins the seated names on the board
  before the engine picks, so the animation can never disagree with the match.
- **The night is the same night.** "Begin the night" opens the solo narration screen — the same
  scripts, voices, language switch, auto-play and replay — with two small seams: finishing returns to
  the board instead of the wheel, and leaving early returns there too, with the board still holding
  "End the night". The phones see Night and wait; nothing about the deal reaches the script.
- **The MC picks the roster.** Starting a match opens the same composition editor the solo game uses:
  the official set for the table size, editable with steppers, with good and evil totals checked
  against the rulebook. The start button stays disabled until the set is legal, and the set the
  picker returns is exactly the set the deal shuffles. The editor lives in the setup feature, so the
  board still never touches a character type.
- **The Lady of the Lake.** The optional token, off by default and switched on in the roster picker:
  after quests II, III and IV its holder examines one player's loyalty, then the token passes to that
  player. The token, its holder and its three uses are public state; the loyalty is not. The host
  reads it from the deal it already holds and sends it to the examiner's phone alone, behind a tap,
  and the board only names the holder and offers a skip when that phone is gone. The engine refuses a
  holder examining themselves or a player who has already used her, and a quest that decides the
  match never stops for the token.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 688 tests pass |
| Team sizes | Pinned to the rulebook table for 5–10 players, every quest |
| Quest IV | Two fail cards at 7–10, one at 5–6; no other quest ever asks for two |
| The deal | Every seat ends with one character, no two alike, and a resend never changes a card; the board prints no character |
| The start | Gated at five seated players; the MC's edited roster is the one dealt; a match starts only once |
| The next step | The night waits for every card; the King is drawn from the seated seats; the board cannot skip into a phone's turn |
| Card art | Every dealable character has its own file; 736 KB of WebP, not 16 MB of PNG |
| Board address | Follows a changed Wi-Fi address; keeps the last one when the network drops |
| Cellular links | Never advertised as the board's address |
| Release APK | Signed **1.13.0+37** (96 016 480 bytes, 91.6 MB); SHA-256 `9C66ECCE3E8731C7008150CEFFF848052CBDB83C9D44263245426862D627746C` |
| Update check | Unit tests pin the numeric comparison, the up-to-date answer, the failure, and the Wi-Fi-only automatic pass; widget tests pin the idle card, the newer release, the in-app download, the progress bar, the mobile-data refusal, the install-permission retry and the APK-less fallback |

Not tested on a device: the update flow. The Wi-Fi auto-check, the streamed download and
Android's installer prompt are covered by unit and widget tests and the release build
compiles the FileProvider and the installer bridge, but no phone was attached during this
release, and no published release is newer than 1.13.0, so the "Update available" branch
could not be walked end to end.

## [1.11.0] — At the table (2026-11-26)

### Added

- **Table Mode, Phase 1.** One device opens a room and shows a six-character code with a QR; every
  other phone types or scans it, gives a name and takes the lowest free seat. The board lists who is
  at the table and whether they are still connected. A phone that loses Wi-Fi returns to its own seat
  with its name; a phone that leaves gives the seat up at once.
- **Two new entries on Home**, under "At the table": **Tablet Mode** (this device becomes the board)
  and **Join a Game**. A device that remembers being a board stops offering "Join a Game", and a
  phone stops offering "Tablet Mode".
- **A second app, Virtual Avalon** (`com.virtualavalon.app`). The board lives there, because hosting
  has to work on a phone as well as a tablet and a board needs none of the solo app's database, voice
  packs or settings. This app keeps the player side; its own host screens are superseded and still
  tested until the split has been used on real hardware.

### Changed

- **The About panel no longer claims the app never touches a network.** It said "works entirely
  offline", which stopped being true the moment Home offered "Join a Game". It now names the one
  exception: Table Mode talks to the other devices at the table over their own Wi-Fi and carries
  names, seats and connection state only.
- **The app asks for `INTERNET` and `CAMERA`.** Both are declared by the features that use them;
  `android.hardware.camera` is marked not required, so a phone without a camera can still install
  and play solo. The universal APK grows from 71.8 MB to 89.2 MB because the scanner bundles ML Kit.
- **Solo mode is untouched.** `New Game` and `Continue Game` still open no socket, ask for no
  permission and behave exactly as they did in 1.10.1.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 511 tests pass (130 widget, 381 unit and database); 393 before this release |
| Privacy | `table_privacy_test.dart` reads the source: no Table Mode file names a character, a role or an allegiance; a seat serialises exactly seat/name/connected; the board screen never sees a token; `GameState` gained no field |
| Probe, loopback | 8 synthetic phones: slowest join 722 ms against the 15 000 ms budget, a dropped phone back at its seat in 11–28 ms, 8 of 8 still seated after a minute, every seat released on leave |
| Device | **Galaxy A36 (SM-A366B), real Wi-Fi, board on the PC**: typed the address, joined as seat 1 (MARC, CONNECTED). Wi-Fi off → "Lost the board — reconnecting (3)…"; Wi-Fi on → same seat 1 on a new TCP socket. Leave → seat released, socket closed |
| Discovery | **Works phone to phone.** On 2026-11-27 a Galaxy A32 typed the A36 board's code and found it on the first attempt, with no PC and no firewall in the path. The earlier "Nothing on this Wi-Fi answered for ABC234" was the PC's firewall dropping the UDP announcement, not the protocol |
| Camera | **Works.** The board was restarted under a new code (`WAZ V6S`), the A32 scanned the QR and the join screen filled in the new code with nothing typed. Negative control first: with the board stopped and the QR out of view, the scanner stayed open on a live preview and decoded nothing |
| Second phone | **Two real phones at one table**: A36 hosting, A32 joining by code and by scan, seat 1 both times, and a leave that put the board back to "0 of 14" |
| Wi-Fi drop | **A32 client, A36 host**: Wi-Fi off → "Lost the board — reconnecting (5)…"; Wi-Fi on → seat 1, MARC, CONNECTED again with nothing retyped. The host's own Wi-Fi address changed during the run (`.3` → `.10`); joining by typed code already followed it, and board 1.0.1 now republishes the printed address and the QR too |
| Release APK | Signed **1.11.0+35** (93 517 551 bytes, 89.2 MB); SHA-256 `1C6F19C825287B1B23821F2D8DE068A0DC7D5454D2D212A1CFCBC56447D880DC`; installed in place over 1.10.1+34 |

Not tested: a real tablet. Seats 2–14 are proven by synthetic clients, not by people. Phases 2–5
of Table Mode — cast, deal, votes, quest cards, board skin — are not built.

## [1.10.1] — Signed, dated (2026-11-25)

### Changed

- **The About panel names who made the app.** Credits read "Design and build: Akiprofit"; the
  project line they replace said "Avalon Companion project", which named nobody. The typography
  acknowledgement is unchanged.
- **The version line is just the version.** It used to append a development phase — "1.10.0 ·
  Phase 12" — which meant nothing to a player opening Settings and had been frozen at Phase 12
  since 1.0.0. `AppInfo.buildPhase` is gone rather than left unreferenced.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 393 tests pass (120 widget, 273 unit and database) |
| Version | `app_info_test.dart` still matches `AppInfo.version` to `pubspec.yaml` (1.10.1) |
| Device | **Galaxy A36 (SM-A366B) over USB**: 1.10.1+34 installed over 1.10.0; Settings → About reads **1.10.1** with no phase suffix, and Credits read "Design and build: Akiprofit" |
| Release APK | Signed **1.10.1+34** release build (71.8 MB); SHA-256 673644FBDA6DA6DF3317C08ECACCD4C01E6DC49F3CD503E269D640BF3B10293D |

## [1.10.0] — The big table (2026-11-25)

### Added

- **Eleven to fourteen players, behind a switch.** Avalon is officially a five to ten player game,
  and a table that cannot fit is the one case the app could not serve. **Settings → Game → Big
  table (11–14 players)** unlocks seats eleven to fourteen in setup. It is off on a fresh install
  and off for every install that upgrades, so the app keeps offering the rulebook's five to ten
  until the MC asks for more.
- **Setup says what it is.** While the switch is on, a line under the player-count chips names the
  sizes as a house rule and warns that one box may not hold enough cards. The manual gains the same
  paragraph and points at the setting.
- **The roster grows with the table.** Eleven and twelve add loyal servants; a fifth Evil seat at
  thirteen and fourteen is a Minion of Mordred, because the four named Evil are already in play.
- Turning the switch off brings a stored default player count back to ten, and **Use the last
  table** is hidden when the stored roster is larger than the app currently offers.

### Changed

- **`AvalonTables` separates the rulebook's ceiling from the app's.** `officialMaxPlayers` stays
  ten — the How to Play team-size table and the copy still describe only the official sizes — while
  `maxPlayers` is fourteen. The house rows are marked with `isHouseTable`, so nothing quietly
  presents them as standard.
- The database moves to v8 for the switch; an existing row is kept and the switch reads as off.
- **The About panel reports the real version again.** It had been left at 1.8.3 through 1.9.0; a
  test now reads `pubspec.yaml` so a release cannot drift from what the app says it is.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 393 tests pass (120 widget, 273 unit and database) |
| House tables | `rules_test.dart` (+12): good/evil and team sizes for 11–14, the house-table marking, a 14-seat roster whose fifth Evil is a Minion, and the Evil share held between 30% and 40% |
| Engine | `engine_test.dart` (+1): a 14-seat match starts with five-card first quests, and 15 seats are rejected |
| Setting | `big_table_setting_test.dart` (+5): off by default in Settings and setup, turning it on unlocks 11–14 with the house note, a 14-seat match is set up and started on a phone, a 12-seat last table is only offered when the switch is on, and a stored 13 falls back to 10 when it goes off |
| Storage | `settings_store_test.dart`: the switch round-trips and a v4 row gains it switched off; `voice_packs_test.dart` still migrates a v6 file |
| Version | `app_info_test.dart` (+1): the About panel's version matches `pubspec.yaml` |
| Device | **Galaxy A36 (SM-A366B) over USB**: 1.10.0+33 walked end to end. Off on the fresh install, Settings offered only 5–10 and setup showed no house line. Turning the switch on changed the tile's description and added 11–14 to both the default-count chips and setup's player rows, with the house note above them. A 14-seat table was then set up and started: 9 good and 5 evil, the fifth Evil a Minion of Mordred, quest teams 5‑6‑6‑7‑7, and the Round Table screen drew 14 seated with no overflow and no Flutter error in logcat. Turning the switch off reverted the description, dropped 11–14 from Settings and setup, and removed the house note |
| Release APK | Signed **1.10.0+33** release build (71.8 MB, `arm64-v8a`, `armeabi-v7a`, `x86_64`); SHA-256 C9F73993968A409133AB61AF019DE42AC2A33DC3AAD30949D03E65289FA994FA. A forced Dart recompile from the current tree produced the same digest, so the tested build and the shipped file are the same bytes |

## [1.9.0] — The round, spoken (2026-11-25)

### Added

- **The phone speaks the round, not only the night.** Seven recorded lines play by themselves at
  the moments the table reaches them: the leader names a team, the vote is approved, the vote is
  rejected, the fourth rejection warns that one more hands the match to Evil, the quest succeeds,
  the quest fails, and the accusation opens. There is no panel and no tap — the screen the table
  is already on says the line.
- **The fourth rejection is called out.** A rejection that leaves one more before Evil wins uses
  a different line, so the table hears what the next rejected team would cost.
- Each line follows the night's rule: the chosen narrator's recording first, the phone's voice
  for a line that voice did not record, silence when the phone has neither. A new announcement
  replaces the one before it, and no screen waits for a line to finish.
- The narration panel's language switch now saves the language for the whole match, so the night
  and the round lines can never disagree about which language the table hears.

### Changed

- **One source for the five-rejection rule.** `AvalonTables.rejectionsBeforeEvil` is read by the
  engine and by the cue instead of a literal in each.
- **The classic pack claims all 21 recordings** — the fourteen night lines and the seven round
  lines — so Dahlia, Grok and Okley all announce the round. A voice that holds only the night
  falls back to the phone for a round line, exactly as a half-finished pack does for the night.
- **A phone without text-to-speech no longer blocks a recording.** `stop()` treats a missing
  engine as nothing to stop; only an engine that is actually running is silenced before a clip.
- **The margins beside the reading column scroll.** On a landscape tablet the layout is a centred
  column, and the glass on either side belonged to no scroll view, so a finger there moved nothing
  while the list in the middle scrolled — the screen read as frozen. Both gutters now drive the
  page's own scroll position, with the same drag and fling. The phone layout is unchanged.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 370 tests pass (115 widget, 255 unit and database) |
| Round cues | `round_cues_test.dart` (+2): a proposed team, an approved vote and a recorded quest play their lines, and opening the accusation plays its line |
| Voice rule | `narration_cues_test.dart` (+11): the recording wins over speech, Filipino uses the `fil` folder, a failed play falls back to speech, a half-recorded voice falls back per line, a phone with neither stays quiet, and only the fourth rejection warns |
| Tablet gutters | `tablet_layout_test.dart` (+1): a drag that lands on the glass beside the reading column moves the page |
| Device | **Galaxy A36 (SM-A366B) over USB**: the round cues were walked on the 1.9.0 build — the proposal, the approved vote and the quest success each started a clip, and quests 1 and 2 played through. Locked to landscape on the rebuilt APK: on team selection a drag beside the reading column moved nothing before the fix, and now scrolls the list on either side with the progress header and the action bar pinned |
| Release APK | Signed **1.9.0+32** built (71.8 MB), zipaligned and verified with the release key; SHA-256 F6B3960576E1639AF3C282BF419B4452AD05142F3F96A3E1CBAC2DC73E6E867F |

## [1.8.4] — Two minutes (2026-11-25)

### Added

- **The accusation has a clock.** Two minutes, on the screen where the table argues over who
  Merlin is. It starts as soon as the screen opens, so the MC never has to touch the phone to
  begin it; the ring pauses and resumes it, and the restart button gives the table another two
  minutes.
- **The last ten seconds are visible and audible.** The numerals and the ring turn red and one
  quiet tick fires at ten seconds, then two heavy taps at zero — a phone lying face down still
  says the time is up.
- **It is a nudge, not a rule.** At zero the screen says "Time's up" and nothing else changes:
  both outcome buttons still work, and the outcome is recorded exactly as the table decided it.
  A table that needs longer is not blocked.
- The accusation screen's copy now says the table has two minutes.

### Changed

- **A bundled voice folder may be capitalised.** Folder names were validated as lowercase, so a
  folder such as `assets/audio/voices/Grok/` was silently skipped — no line played and the picker
  never showed it. Names now accept capitals; the guard that keeps a folder from naming a path
  outside its own directory is unchanged. `Grok` is listed in `pubspec.yaml` and appears in the
  voice picker.
- **A voice may hold more recordings than the app plays.** The bundled-voice test now requires at
  least the fourteen night lines instead of exactly them, so the seven round-line recordings can
  sit in a pack unused instead of failing the build. The registry still does not claim them: the
  app plays the night only.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 358 tests pass (112 widget, 246 unit and database) |
| Clock | `endgame_test.dart` (+3): 2:00 down to 0:00 with the last ten seconds red, the ring pauses and resumes, restart returns to 2:00, and the outcome can still be recorded at zero |
| Voices | `voice_packs_test.dart` (+1): a capitalised folder is a voice, and every bundled folder is listed in `pubspec.yaml` |
| Device | **Galaxy A36 (SM-A366B) over USB**: installed over 1.8.3 and kept the saved match; the clock started itself at 2:00, ticked down, paused and resumed from the ring, reached 0:00 in red with **Time's up**, and **Merlin survived** still opened its confirmation at zero |
| Release APK | Signed **1.8.4+31** built (71.8 MB), zipaligned and verified with the release key; SHA-256 F85B043968DE6C25704063187B9D805536D5A2C2F4CF81EC69AFAF9CB0D43FBD |

## [1.8.3] — No halo (2026-11-24)

### Changed

- **The buttons no longer cast a glow.** 1.8.2 put a 25% gold halo under the gold and destructive
  faces. Against the photographic plates it could not be seen: decoration that costs nothing and
  reads as nothing. The face is now the gradient, the hairline and the catch of light along the top
  edge only, so a button sits **in** the artwork instead of floating over it.
- `AppColors.goldGlow` and `AppColors.dangerGlow` are removed with it — no unused tokens left behind.
- A regression test holds the decision: the button's own `BoxDecoration` must have no `boxShadow`
  and must keep a gradient.
- **Dialogs now end in the app's own buttons.** The vote outcome, the quest result, the quest
  confirm, the voice-name prompt and the custom-delay dialog ended in bare `TextButton`s — or in a
  row — which read as links beside the gold actions on the screen behind them. One shared
  `DialogActions` block gives every dialog a dominant action and a quiet way out, stacked full
  width, with the same faces as the rest of the app. `ConfirmationDialog`, the two PIN prompts and
  Clear history were folded onto it as well, so six near-copies became one.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 354 tests pass (348 + 6; widget 109, unit and database 245) |
| Buttons | `buttons_test.dart` (6 tests): the geometry, tap target, disabled and loading states, the outline and destructive faces, and a new test that the face carries no shadow while keeping its gradient |
| Device | **Galaxy A36 (SM-A366B) over wireless debugging**: installed over 1.8.2 on the phone; the quest record dialog and the quest result dialog were walked, and Undo the result returned to the count with the cards kept |
| Release APK | Signed **1.8.3+30** built (66.5 MB), zipaligned and verified with the release key; SHA-256 77CC902BB3C88E1F5AF8CFBC94A4D5FE82D53BFF7026F80CB41BF188016B3958 |

## [1.8.2] — Struck gold (2026-11-23)

### Changed

- **Every button in the app has a new face.** One shared surface, `ButtonFrame`, now draws the gold
  action, the outline action and the destructive one: a gold gradient lit from above, a hairline
  along the edge, a catch of light across the top like struck metal, and a warm glow so the button
  lifts off the artwork instead of sitting flat on it. Height goes from 52 to 56 and corners from
  12 to 16, so the target is easier to hit at a table.
- **The press is physical.** The face sinks with a 2-point step under the thumb, the content steps
  down with it, and the ripple runs in gold.
- **The outline action is filled**, not hollow: a dark surface between two shades with a muted-gold
  rim and a gold icon. It still reads as the second action at a glance, but it reads as a button.
- **The destructive action gets the same treatment** in the danger colour, with its own glow, so a
  delete never looks like a save.
- Disabled actions keep their shape at 45% instead of 40%, so the label stays readable while it is
  clearly unavailable.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 353 tests pass (348 + 5; widget 108, unit and database 245) |
| Buttons | `buttons_test.dart` (5 tests): the gold action fills the row at 56, a compact action sizes itself when width is unbounded, a tap fires and a disabled face refuses it at 45% opacity, a loading action shows a spinner and refuses the tap, and the outline and destructive faces share the same height |
| Device | **Passed on a Galaxy A36 (SM-A366B) over wireless debugging.** The signed release was installed over 1.8.0 and every button was checked on the phone |
| Release APK | Signed **1.8.2+29** built (66.5 MB), zipaligned and verified with the release key, installed over 1.8.0 on the Galaxy A36 (SM-A366B) and opened; SHA-256 A7B22F8F6539FD3E3E6CE46CF2B700F50E31C5F5B29497659C7E811C8CF5F41E |

## [1.8.1] — The bar that would not leave (2026-11-23)

### Fixed

- **The undo offer no longer sits on the table for the rest of the quest.** After the MC
  confirmed a team, "Quest team sent to the vote." with **Undo** covered the vote count and stayed
  there — across the dashboard, the vote screen and every screen after it — until the app was
  restarted. The framework's own snackbar clock never starts once `MaterialApp.router` swaps the
  route, so the bar was never taken down.
- The bar now carries its own clock (`showTimedSnackBar`): it closes when its duration is up, and
  the clock is dropped with the bar when Undo or a new message closes it early. The same helper is
  used by the other bars in the app — the PIN messages, the history delete result and the voice
  import result — which could stick in the same way.
- Two tests in `team_selection_test.dart` hold the line: the offer appears on the vote screen and
  can still be undone, and it is gone nine seconds later.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 348 tests pass (347 + 1) |
| Undo bar | `team_selection_test.dart`: the offer shows on the vote screen, Undo returns to team selection, and the bar is gone after nine seconds |
| Device | Not claimed for the 1.8.1 build itself: the phone dropped off wireless debugging while it was built. The same code was walked on the phone in **1.8.2** — the offer appears on the vote screen and is gone twelve seconds later, against an eight-second timer |
| Release APK | Signed **1.8.1+28** built (66.5 MB), zipaligned and verified with the release key; SHA-256 00313985D57E7E7FE42E70F2C4A7953DD0E3553C863133159A516FBFD01D4058 |

## [1.8.0] — Hear it before you pick it (2026-11-20)

### Added

- **Every voice has a play button.** In **Settings → Narrator voice**, the button beside a name
  plays that narrator's first night line — *Everyone, close your eyes and place one fist on the
  table* — so the MC hears Dahlia and Okley back to back before choosing. Tap again to stop, and
  the sample stops when the list closes.
- **The sample follows the table's language.** An English table hears the English recording; a
  Filipino table hears the Filipino one. A voice that recorded only one language still samples,
  playing the language it has instead of going silent.
- A voice with no recordings at all shows a muted button rather than pretending to play.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 347 tests pass (343 + 4) |
| Picker | `voice_picker_test.dart` (+4): the shipped voice samples its Dahlia line, an imported voice samples its own folder, a Filipino table gets the Filipino file, a one-language voice falls back, and closing the list stops the clip |
| Device | Walked on the Galaxy A36 (SM-A366B) with 1.8.0+27: the play button turns into a stop square and `dumpsys audio` shows the app's `MediaPlayer` at `state:started`; tapping the other voice stops the first; closing the list leaves no player running |
| Release APK | Signed **1.8.0+27** built, zipaligned, verified with the release key and installed over 1.7.2 |

## [1.7.2] — Okley (2026-11-20)

### Added

- **A second narrator ships with the app.** Okley's 28 recordings — all 14 night lines in
  English and in Filipino — are bundled under `assets/audio/voices/okley/`, so the table can
  switch narrator from **Settings → Narrator voice** without a rebuild, a download or a zip.
  Dahlia is still the default; the choice is remembered per device.
- Two tests guard the folder: one fails if a bundled voice folder is missing from
  `pubspec.yaml` (Flutter asset folders are not recursive, so an unlisted folder is silent),
  and one fails if Okley's set is incomplete or its name does not read as **Okley**.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 343 tests pass (341 + 2) |
| Voice tests | `voice_packs_test.dart` (19 tests): the folder is listed, every line is present in both languages, and the pack is named Okley |
| Device | `clip_playback_test.dart` passes on the Galaxy A36 (SM-A366B); the release app lists **Dahlia** and **Okley**, each English 14/14 · Filipino 14/14, and choosing Okley sticks after the dialog closes |
| Release APK | Signed **1.7.2+26** built (66.5 MB), zipaligned, verified with the release key and installed over 1.7.1 |

## [1.7.1] — Dahlia's folder (2026-11-20)

### Changed

- **The narrator has a name and a folder.** Her 28 recordings now ship under
  `assets/audio/narration/Dahlia voices/{en,fil}/`, so the narration folder can hold more than
  one voice, and the built-in voice is listed as **Dahlia** in Settings. Extra narrators still
  go under `assets/audio/voices/<pack>/` and are picked in **Settings → Narrator voice**.

### Fixed

- **A space in the narrator folder silenced the narration.** Flutter writes asset names into
  the APK percent-encoded — `Dahlia voices` becomes `Dahlia%20voices` — and the native player
  opened the readable path with `AssetManager.openFd`, which missed it and fell through to the
  phone's text-to-speech. The clip channel now encodes the key first, so every recorded night
  line plays from the bundle again. Found by the device gate, not by the host tests.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 341 tests pass |
| Device | `clip_playback_test.dart` passes on the Galaxy A36 (SM-A366B): a night line decodes from the `Dahlia%20voices` path in the APK |
| Release APK | Signed **1.7.1+25** built (64.0 MB), zipaligned, verified with the release key and installed over 1.7.0 on the Galaxy A36; SHA-256 `d22b36cc…74b6b57` |

## [1.7.0] — Table safety (2026-11-19)

### Added

- **A step can be taken back.** The proposal you just sent, the vote you just resolved and the
  quest you just recorded each offer **Undo** until anything else happens in the match. The
  previous snapshot is restored, the row the step wrote is deleted with its log line, and the
  previous screen stays exactly as it was — a misheard seat is corrected instead of recounted
  from the top.
- **A win can be rewound.** Undoing the quest that ended the match reopens it: the result, the
  finished timestamp and the winner all go back to the state before that quest. The offer is
  single-step: resolving a newer vote or quest replaces it, and any other action withdraws it.
- **The dashboard says what to do next.** One short line under the score names the next table
  action for the current phase — start the narration, draw the King, choose the team, count the
  vote, count the cards, or settle the accusation — so a first-time MC never has to guess.

### Changed

- The quest confirmation now says the result **can be undone from the result dialog**, instead
  of saying it cannot be edited.
- The old footer hint card is gone; the same guidance now sits at the top of the dashboard body,
  where it scrolls with the rest of the page at 200% text instead of fighting the fixed bar.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 341 tests pass (328 + 13) |
| Undo state | `persistence_test.dart` (+6): a proposal, a vote and a quest each restore the previous snapshot; a stale token is refused; any other action clears the offer; a quest that ended the match reopens it; the accusation is never undoable |
| Undo storage | `game_repository_test.dart` (+3): the newest vote or quest and its event are deleted in one transaction, a proposal-only undo leaves the log intact, and a finished match becomes the match in progress again |
| Undo UI | `voting_test.dart` (+1) and `quest_resolution_test.dart` (+1): the dialog's Undo returns to the live count with the same tally or cards, and the step can be recorded again; `team_selection_test.dart` (+1): the proposal snackbar undoes the team and the dashboard offers Continue Team Selection |
| Phase hint | `team_selection_test.dart` (+1): the hint names the narration in Preparation and the quest team in Day |
| Device pass | **Passed on a Galaxy A36 (SM-A366B) over wireless debugging.** The three integration tests ran in two clean invocations — `app_test.dart` (2) and `clip_playback_test.dart` (1): the settings switch writes to the installed database, a match starts on the real store, no table has a role column, and a recorded night line decodes in English and Filipino |
| Release APK | Signed **1.7.0+24** built (64.0 MB), zipaligned, verified with the release key, installed on the phone and opened; SHA-256 `66f84332…d1657f06` |

## [1.6.0] — The manual (2026-11-19)

### Added

- **How to Play now teaches Avalon, not the app.** The page is a user manual in play order:
  before you begin, set up the table, know the characters, the night, every round, team size,
  rules that catch people out, the final accusation, how to win, using the app, at the table.
  It covers the physical deal, the approve and reject cards, the leader token, and what each
  character knows — in the same order the night is actually run.
- **The numbers are the engine's.** The team-size table is drawn from `AvalonTables` for every
  count from 5 to 10 and every quest, so the manual cannot disagree with the app. The two-fail
  rule on quest 4 at seven or more players, the strict majority, the five-rejection loss, the
  clockwise token and both victory paths are stated the way `GameEngine` implements them.
- **The night section follows the recording.** Close eyes, minions without Oberon, Merlin seeing
  every evil player except Mordred, Percival seeing two possible Merlins, then the first Lord.
  A character who is not in play gets no step, exactly as in narration.
- **The MC's part is marked at each step** — New Game, Preparation, Begin the match, Open Night
  Narration, Choose the Quest Team, Open the Vote, Resolve the Quest, Begin the Accusation, See
  the Result — so one person can hold the phone and still follow the table.
- **"At the table" advice:** eyes closed means eyes closed, never show a card, Merlin must be
  useful without being obvious, Evil can pass a quest to buy trust, and house rules are agreed
  before the deal.

### Changed

- The old page's three short sections became **eleven**, and "What this app does" became the
  opening "Before you begin", which now explains the game first and the phone second.
- The page remains one scrollable list of section cards, centred in the same 600 dp column as
  every other screen; no new route or stored state.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 328 tests pass (325 + 3) |
| Manual coverage | `how_to_play_test.dart` (3): opening copy, setup and the night order, the quest table, the majority/rejection/two-fail rules, the accusation and both victory paths — scrolled end to end at phone size |
| Content accuracy | Team sizes and the two-fail threshold come from `AvalonTables`; vote, token and victory wording matches `GameEngine`; the night matches `NightScript` |
| Device pass | **Passed on a Galaxy A36 (SM-A366B).** The three integration tests ran on the phone: a settings switch round-trips through the installed database, a match starts on the real store with no role column in any table, and a recorded night line decodes in English and Filipino. The manual was also opened on the device and scrolled from **Before you begin** to **At the table**; the quest table rendered with its header |
| Release APK | Signed **1.6.0+23** built (63.9 MB), installed over 1.4.0 on the phone, and published as [**v1.6.0**](https://github.com/Akiprofit/avalon-companion/releases/tag/v1.6.0) with `Avalon-Companion-1.6.0.apk` (SHA-256 `5f87bbee…c5e0f`) |
| Voice import | **Still unverified on hardware:** no voice recordings ship with this build, so the picker and zip unpacking were not exercised on the device |

## [1.5.0] — Narrator voices (2026-11-18)

### Added

- **A voice is a pack, not a file.** The night is fourteen separate lines, so a
  voice answers for each one on its own. A pack that records some of them still
  works: the lines it did not record are spoken by the phone, one line at a time,
  instead of going silent.
- **Import a voice from Settings → Narrator voice.** The system file picker hands
  the app a `.zip`; the recordings inside `en/` and/or `fil/` are unpacked into
  app storage, the MC names it (**Voice of Dahlia**), and it becomes the narrator.
  A zip with the MP3s at its top level is read as English. Nothing is uploaded.
- **Rename, hide, delete.** The shipped narrator and any bundled voice can be
  renamed or hidden from the list; an imported voice can be deleted for real,
  recordings included. Deleting or hiding the voice in use returns the match to
  the shipped recordings rather than to silence.
- **Bundled voices.** A rebuild can ship extra voices by dropping
  `assets/audio/voices/<pack>/en/` (and `fil/`) into the project, listing each
  language folder in `pubspec.yaml`, and optionally naming it in `voice.json`.
  `assets/audio/voices/README.md` documents the layout.

### Changed

- **Settings → Narration** now leads with the voice in use and what it covers
  ("English 14/14 · Filipino not recorded"), then the language and the fallback
  voice controls. A hidden voice stays usable for a match already running and
  comes back from **Hidden voices**.
- **Drift schema v7** adds the `voicePacks` table and `settings.voicePackId`.
  Upgrade keeps every saved match, the history and every setting; bundled voices
  are seeded on first read.
- **`archive` 3.6.1** (pure Dart, already in the pub cache) reads the zip. The
  file picker and the voices directory come from a Kotlin MethodChannel
  (`com.avalon.companion/voices`); `MediaPlayer` now accepts an absolute path as
  well as an APK asset, so an imported recording plays exactly like a bundled one.
- The web build still compiles: `dart:io` is isolated behind a conditional
  export, and the import action is hidden where the filesystem is not available.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 325 tests pass (300 + 25) |
| Voice coverage | `voice_packs_test.dart` (17): asset manifest parsing, readable names and `voice.json`, a pack missing a language, zip folders/flat/junk/not-a-zip, path-climbing ids, unique folder ids, DB round trip, the v6 → v7 upgrade, rename and hide, and install/delete of real files in a temp directory |
| Narration coverage | `narration_controller_test.dart` (+3): the chosen pack's own path is played, a line it did not record falls back to speech, and an unknown pack falls back to the shipped recordings |
| Settings coverage | `voice_picker_test.dart` (+5): the coverage label, switching voices, renaming, deleting the active imported voice, and hiding the bundled one (which offers Hide, never Delete); `settings_store_test.dart` also round-trips the chosen voice |
| Device pass | **Not run.** No phone was attached to this machine, and no voice recordings ship with this build, so the file picker, the unpacking and the absolute-path playback are covered by unit and widget tests only |
| Release APK | **Not built for 1.5.0 yet** |

## [1.4.0] – History selection (2026-11-17)

### Added

- **Long-press a match to select it.** A finished or abandoned match buzzes, dips and lifts with
  a gold border and a springing check. The app bar becomes **“N selected”** with **Select all**
  and **Delete** actions.
- **Multi-select.** Tap cards to add or remove them while selecting, long-press to add another,
  or use **Select all**. The running match is never selectable and is marked with a lock; trying
  to select it explains that it must be finished or abandoned first.
- **Delete only what is selected.** The confirmation names the count, the delete is by exact id,
  and the store refuses an in-progress id even if a stale selection sent one. Cancelling keeps the
  selection so a second look costs nothing.
- **Motion and haptics.** The app bar title and count cross-fade, checks spring in, the card
  pulses under the finger, cards fade and rise in with a small stagger, and deleted cards collapse
  out of the list. A medium haptic fires on selection; the existing Haptics setting still turns it
  off. Every animation honours the system's reduced-motion flag.

### Fixed

- **Settings → About showed version 1.1.0.** `AppInfo.version` was hard-coded and had not followed
  the releases. It now reads 1.4.0.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 300 tests pass (291 + 9) |
| New store coverage | `game_repository_test.dart`: exact ids go, the running match is refused even when passed, and an empty or unknown selection deletes nothing |
| New screen coverage | `history_test.dart`: long-press and tap counts, in-progress refusal, select-all, cancel keeps selection, confirm deletes and reaches the empty state, and system back leaves selection mode |
| Clear history | the existing oldest-N/all dialog and its six tests are unchanged and still pass |
| Device pass | Galaxy A36 (Android 17), installed over 1.3.1: selected the abandoned match, saw the in-progress lock, confirmed the dialog, got **Deleted 1 match.**, the in-progress record stayed, and Settings → About read 1.4.0 |
| Release APK | 63.0 MB (66,048,666 bytes), `versionName` 1.4.0, `versionCode` 21, arm64-v8a + armeabi-v7a + x86_64 |
| Signature | one signer, `CN=Avalon Companion`, SHA-256 `1aa864f1…a570b808` — the same key as 1.0.0–1.3.1; APK SHA-256 `B84CF79D…4D5178F0` |
| GitHub release | `v1.4.0` published with `Avalon-Companion-1.4.0.apk`; its digest matches the local build |

## [1.3.1] – Device-pass fixes (2026-11-17)

### Fixed

- **The night title fits.** The night screen's app bar now reads **THE NIGHT**. *NIGHT NARRATION*
  was truncated to "NIGHT NARRAT…" on a 360 dp phone once **End night** moved into the bar beside
  it.
- **An unfinished record does not claim the match ended.** Opening an in-progress match from
  history now says "No quest has resolved yet." instead of "No quest was resolved before the
  match ended."

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 291 tests pass (290 + 1) |
| Device pass | Installed over 1.1.0 on a Galaxy A36 (Android 17): the in-place upgrade kept the stored match, and the full loop — night, draw, team, vote by seat, quest — ran on the release build |
| New coverage | `narration_controls_test.dart` asserts the shorter title; `history_test.dart` opens an unfinished record and checks its wording |
| Release APK | 62.9 MB (65,999,270 bytes), `versionName` 1.3.1, `versionCode` 20, arm64-v8a + armeabi-v7a + x86_64 |
| Signature | one signer, `CN=Avalon Companion`, SHA-256 `1aa864f1…a570b808` — the same key as 1.0.0–1.3.0; APK SHA-256 `4B64481B…CDE41105` |
| GitHub release | `v1.3.1` published with `Avalon-Companion-1.3.1.apk`; its digest matches the local build |

## [1.3.0] – UI/UX pass (2026-11-17)

### Changed

- **The vote is counted by seat.** The voting screen marks each player approve or reject once
  instead of asking the MC to tap two steppers until they add up. Tapping the same side again
  clears the seat, and tapping the row cycles approve → reject → uncounted, so a misheard vote
  is corrected on the seat it belongs to. *Resolve* stays disabled and reads "Count N more
  votes" until every seat is marked; the rule engine still receives the two totals.
- **The discussion timer is a ring.** A 76 dp ring shows the remaining share of the round, gold
  until the last 10 seconds and danger red after that. The ring starts, pauses and restarts the
  clock, with pause and reset beside it. The clock clicks once at 10 seconds and
  `Feedback.alarm()` double-taps at zero, so the end is audible from across the table.
- **Night controls are separated.** *End night* moved to the app bar as a labelled action behind
  a confirmation, and the narration transport is now previous, replay, play/pause and next.
  The English/Filipino switch moved to the top of the panel instead of sitting under the
  transport, where it crowded the thumb row.
- **One quest board.** The dashboard's five quest markers and the separate "Past quest teams"
  card are now a single **The quests** board: the markers, then the team that went on each
  resolved quest, with the empty card explaining itself in one line. The victory screen uses the
  same board instead of a second section. `QuestLog` became `QuestBoard`
  (`lib/core/widgets/quest_board.dart`).
- **The table is a grid.** The dashboard roster is a two-column grid of seat tiles — number,
  name, leader crown, gold mark for the quest team — instead of a ten-row list. Same two columns
  on a tablet, inside the existing 600 dp column.
- **Home leads with the live match.** While a match is in progress, home opens with a hero card
  showing the table size, quest number, phase and resolved quests, with **Continue Game** as the
  gold action and **New Game** demoted beneath it. The duplicate History and Settings cards are
  gone — the bottom navigation already reaches both — leaving How to Play as the only card.
- **History opens a record.** A stored match is now tappable and opens a sheet with the result,
  the quests and the team that went on each one. It reads only what was stored — the summary
  gained `questTeams` and `rejectionCount` — so the sheet has no player names and no roles.
- **The last table is reusable.** Setup offers **Use the last table** when it has a stored table:
  one tap restores the player count and every name from the most recent match (`lastRoster()`),
  still editable. Names only — there is no role to restore.
- **Empty states explain themselves.** A dashboard with no match and a vote under way for no team
  now show the standard `EmptyState` with a way back, instead of a blank body or two lines of
  text.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 290 tests pass (286 + 4) |
| New coverage | `voting_test.dart` rewritten for seat marking, clearing and correction; a ring test in `team_selection_test.dart`; `narration_controls_test.dart` for the night layout and the End night confirmation; `home_dashboard_test.dart` for the live-match hero, the removed duplicate cards and the two-column seat grid; `history_test.dart` for the detail sheet; `last_table_test.dart` for the restored table |
| Updated coverage | `quest_log_test.dart` now reads the merged board; `history_test.dart` reaches history through the bottom navigation; `match_setup_test.dart` checks the hero copy; `voting_test.dart` covers the no-vote empty state |
| Release APK | `flutter build apk --release` succeeds: 62.9 MB (65,999,270 bytes), `versionName` 1.3.0, `versionCode` 19, arm64-v8a + armeabi-v7a + x86_64 |
| Signature | one signer, `CN=Avalon Companion`, SHA-256 `1aa864f1…a570b808` — the same key as 1.0.0–1.2.0; APK SHA-256 `25E1660B…C05761D3` |
| GitHub release | `v1.3.0` published with `Avalon-Companion-1.3.0.apk`; its digest matches the local build |

## [1.2.0] – Tablet layout (2026-11-17)

### Changed

- **One layout for every screen size.** The `AvalonScreen` shell now bounds the body to a
  600 dp column and centres it, so the same layout that fills a phone fills the middle of a
  tablet instead of stretching every card and line of text across the glass. The bottom
  action bars keep the same width as the content — a gold button stays a button, not a band —
  while the navigation bar still runs edge to edge and centres only its three items.
- Nothing else changed: no breakpoints, no second layout, no new screens. A tablet gets the
  phone UI, readable and centred.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 280 tests pass |
| New tablet gate | `test/widget/tablet_layout_test.dart`: 360×780 phone keeps the full-width layout; home, settings, history, setup and how-to-play centre a 600 dp column at 800×1280; a ten-player dashboard at 1280×800 keeps its action column; the night panel fits 1280×800 at 1.3× and 2.0× text; the navigation band stays a bar and its taps still land |
| Release APK | `flutter build apk --release` succeeds: 62.6 MB (65,655,374 bytes), `versionName` 1.2.0, `versionCode` 18, arm64-v8a + armeabi-v7a + x86_64 |
| Signature | one signer, `CN=Avalon Companion`, SHA-256 `1aa864f1…a570b808` — the same key as 1.0.0 and 1.1.0; `zipalign -c -p 4` passes; APK SHA-256 `9F0E06CD…D02AA78` |
| GitHub release | `v1.2.0` published with `Avalon-Companion-1.2.0.apk`; its digest matches the local build |

### Known limits

- No physical tablet was available. Tablet support is proven in widget tests at 800×1280 and
  1280×800 logical pixels, not on a bought device.

## [1.1.0] - Recorded narrator and past quest teams

### Added

- **Recorded narrator.** The night is now read by the recordings made for the app — 14 night
  lines in English and 14 in Filipino under `assets/audio/narration/` — instead of relying on
  the phone's voice. `AndroidClipService` plays them over a new
  `com.avalon.companion/clips` channel backed by `MediaPlayer` reading `flutter_assets`, so the
  audio ships inside the APK and is never downloaded. Volume follows Settings; the recordings
  play at the pace they were made, and the speed slider shapes only the fallback voice.
- **Past quest teams.** The dashboard lists every resolved quest with its outcome and the
  players who went on it, and the result screen closes with the same list. Teams are public
  state — what the table saw when it approved them — and are stored with the match so the board
  can be read back after a reload. `GameState.questTeams`, `teamForQuest()` and `questLog`
  expose them; `GameEngine.recordQuest` records them alongside the result.

### Changed

- The speech engine is now the fallback narrator, used only for a line with no recording or a
  clip that cannot play. Settings gains a caption saying so and the voice picker is renamed
  **Fallback voice**; the "no voice installed" notice is hidden while the current line has a
  recording.
- Drift schema v6 adds `games.questTeams` (`1,3;2,4,5`), migrating older rows to an empty value.
  A match finished before this build shows its quest results but cannot show its teams.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 274 tests pass |
| Release APK | `flutter build apk --release` succeeds: 62.6 MB, `versionName` 1.1.0, `versionCode` 17, arm64-v8a + armeabi-v7a + x86_64 |
| Audio inside the APK | 28 MP3s (2.57 MB) present as **stored** entries under `assets/flutter_assets/assets/audio/narration/en/` and the matching `fil/` folder, so `MediaPlayer` can open them with `AssetManager.openFd` |
| Bundle guard | `test/unit/narration_clips_test.dart` now also fails if `pubspec.yaml` stops listing a language folder — the first build shipped only the folder's README, because Flutter asset folders are not recursive |
| Signature | one signer, `CN=Avalon Companion`, SHA-256 `1aa864f1…a570b808` — the same certificate as the installed 1.0.0; `zipalign -c -p 4` passes; SHA-256 of the APK `D7A4D72F…ECBBD9EC` |
| Device: upgrade | `adb install -r` over the release-signed 1.0.0 succeeded on a Galaxy A36 (Android 17), keeping the match and settings saved by 1.0.0. The app opened on Home with **Continue Game** and "In progress: 5 players, quest 1 of 5", so the schema v6 migration ran against a real database |
| Device: recorded narrator | `integration_test/clip_playback_test.dart` passed on `RFCY30E0LRT`: the English and Filipino `night.end` clips both decoded and finished from inside the installed APK (played at volume 0, so only decoding is asserted) |
| Device: saved audio | the test also proves `MediaPlayer` can open the MP3s with `AssetManager.openFd`, which is what the stored (uncompressed) entries are for |

### Known limits

- The seven round lines are defined but never played, so they have no recordings; enabling them
  later will need audio to avoid a change of narrator mid-match.
- The device test run installs a debug build and Flutter uninstalls the app when the run ends, so
  the matches the phone held before it are gone: the phone now has a fresh 1.1.0 install, not the
  upgraded one. The upgrade itself kept its data (see the Device: upgrade row); the loss came
  from the test harness, not the app. `android/app/build.gradle.kts` now signs debug builds with
  the release key when `key.properties` exists, so the test can install over the release app
  without an uninstall — it is Flutter's teardown after the run that removes the package.
- The upgrade test could only be run once, because the test uninstalled the app afterwards.

## [1.0.0] – Phase 12 Android release

The first release build: the same app Phase 11 verified, packaged, signed and installed on a
phone. No game rule changed.

### Added

- A signed release APK, built with `flutter build apk --release` against the NDK that
  `android/app/build.gradle.kts` pins, so AGP strips Flutter's engine with `llvm-strip` and the
  APK ships at **60.0 MB** instead of the ~500 MB the unstripped build produced. The build is
  signed by the keystore named in the gitignored `android/key.properties`, verified with
  `apksigner verify` (signer `CN=Avalon Companion`) and `zipalign -c -p 4`, and carries version
  `1.0.0` (`versionCode` 16), `minSdk` 24, `targetSdk` 36 and the arm64, arm and x86_64 ABIs.
- `tool/make_icons.ps1` and the README's build and install guide, so the next build — launcher
  icon, splash, signature and install — can be reproduced from a clean checkout.

### Changed

- `pubspec.yaml` version `1.0.0+16`; the app's About footer reads **Phase 12**.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 257 tests pass |
| `flutter test integration_test` | 2 tests pass on the Galaxy A36 `RFCY30E0LRT` |
| Release build | 60.0 MB APK, `versionName` 1.0.0, `versionCode` 16, arm64-v8a + armeabi-v7a + x86_64 |
| Signature | `apksigner verify` reports one signer, `CN=Avalon Companion`, SHA-256 `1aa864f1…a570b808` |
| Alignment | `zipalign -c -p 4` passes |
| Install | `adb install` succeeds on a clean phone; the app launches to Home with **v1.0.0** in the splash |
| Launcher icon | shown by One UI at its own mask: navy plate, gold shield, no white edge and no crop |
| Device: 10 players | the setup screen reads "10 players — 6 good, 4 evil" with ten seats |

## [0.12.1] — Phase 11 QA

No game rule changed in this release: it is the QA pass over the finished product, adding the
coverage that was still missing, the device evidence to go with it, and a way to clear the match
history.

### Added

- **Clear history** on the History screen. The `delete_sweep` action in the section header opens
  a dialog that takes a number of matches, or **All N**. Deletion starts at the bottom of the list
  — the oldest match — and never touches a match still in progress, because that is the match
  **Continue Game** offers. The count, the button label ("Delete the oldest 2", "Delete all 3
  matches") and the confirmation say exactly what goes, and the action is disabled rather than
  hidden when there is nothing to delete. `MatchStore.deleteHistory(count:)` deletes the
  finished and abandoned rows in one transaction ordered by `updatedAt`, so the votes, quests,
  events and seats of each deleted match go with it.
- `DangerButton`, the single red-fill control in the design system, used by
  `ConfirmationDialog` and the clear dialog.
- `integration_test/app_test.dart`, the first on-device test. It boots the real app against the
  installed SQLite file, flips **Team approval vote** and reads the stored row back, then creates
  a match and inspects the live schema. Run it with `flutter test integration_test -d DEVICE_ID`
  while a phone is connected; it leaves the database as it found it.
- `integration_test` development dependency.

### Changed

- The schema privacy gate covers the whole database, not just the players table. It walks
  `games`, `players`, `quests`, `team_proposals`, `game_events` and `settings` and fails on any
  column that could tie a character or an allegiance to a seat. Words are matched per underscore
  token, so `games.assassination_outcome` — the public record of whether Merlin was named — stays
  valid. The on-device test repeats the same scan against the database the app is writing to.
- `pubspec.yaml` version `0.12.1+15`.

## [0.12.0] — Optional team approval vote

### Added

- **Team approval vote** (Settings → Game). The base game's approve/reject vote can be switched
  off for a house rule. With it off, confirming a team sends the table straight to quest
  resolution: no tally is recorded, the rejection counter stays at zero, and five rejections can
  never end a match. Team size, seat checks and the quest 4 two-fail rule are unchanged, and the
  leadership token still passes to the next player — or to the wheel — once the quest is
  resolved, so one player does not lead every round.
- The progress strip reads **VOTE Off** instead of a rejection counter while the vote is off,
  the team selection screen says the team goes straight to the quest, and How to Play mentions
  the house rule.

### Changed

- `GameEngine.proposeTeam` takes `skipVote:` and opens `Phase.questResolution` directly;
  `GameEngine.recordQuest` hands the leadership token on when the quest was resolved without a
  vote, while the wheel keeps the serving King so its draw can still leave them out.
- Drift schema version 5 adds `Settings.team_vote_enabled`, default on, with an explicit
  `addColumn` migration from v4. The switch is read when a team is confirmed, so an interrupted
  match carries on normally.
- `GameProgressHeader` takes `showRejections:` so no in-game screen advertises a rule the table
  has turned off.
- `pubspec.yaml` version `0.12.0+14`.

### Icon

- New launcher icon from `assets/branding/new_app_icon.png`. The source is a mockup with the
  artwork on a white plate, so every density was rebuilt from the art alone: the legacy and round
  icons are clipped by their own mask, and the adaptive foreground sits on the app's navy
  `#04101D` plate with transparent corners, so no white edge shows under any launcher shape.

### Fixed

- **Play Again** now lands on the round table with the fresh match already waiting. It used to
  bounce through the setup preparation screen, whose "Begin the match" button starts a match from
  the setup draft — and that draft had just been cleared, so the button stayed disabled and the
  new match could not be started at all. The roster, the composition and every setting, including
  the approval-vote switch, still carry over, and the finished match keeps its result.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 247 tests pass (8 engine/controller and 4 widget tests new; the simulation suite now plays every player count with the vote both on and off) |
| Engine rules | `test/unit/team_vote_setting_test.dart`: off goes straight to the quest with no tally, on still votes, size and seat checks unchanged, the token passes on, the wheel still excludes the serving King, a whole match without a vote counts no rejection, quest 4 still needs two fail cards |
| Settings storage | `test/unit/settings_store_test.dart`: the switch round-trips through `Settings`, defaults to on, and drift schema v5 migrates from v4 |
| Screen flow | `test/widget/team_vote_setting_test.dart`: the switch and its live caption, off → quest resolution with no voting screen, on → the vote, a questless-of-vote round returning to the day with the token moved |
| Simulation | `test/unit/game_simulation_test.dart`: 40 seeded matches per player count across both King modes and both vote modes, exactly one victory path fires, no rejection is ever counted without a vote |

## [0.11.0] — Advanced game settings: King every round, narrator extra delay

### Added

- **King selection mode** (Settings → Game). *Automatic* spins the wheel at the start of every
  round and sends the table straight to it after a resolved vote or quest, so a new King leads
  each quest; *Manual* (the default) leaves the wheel closed until the MC opens it, and the
  leadership token keeps its own order. Either way the wheel leaves out the King who has just
  served, so nobody leads twice in a row while somebody else can lead. The opening draw of a
  match still takes the whole table. A "Draw a new King" action appears on the dashboard in
  manual mode.
- **Narrator extra delay** (Settings → Narration). 0, 1, 2, 3, 5, 7 or 10 seconds, or a custom
  0–20 seconds. The extra silence starts only after the line has finished speaking (the TTS
  completion callback, or the length estimate when the phone has no voice), is added to the
  script's own beat, and is cancelled by pause, skip, replay or leaving the screen. Settings
  shows the effect in plain words: "Each narration slide will wait an additional 3 seconds
  before continuing."
- The "Automatic narration" switch now starts the night reading on its own, which is what makes
  the extra delay apply without the MC pressing play.

### Fixed

- The wheel no longer claims "every seat takes part in the draw" once the serving King is
  standing down; the caption follows the same rule as the draw itself.

### Changed

- `GameEngine.resolveTeamVote` and `recordQuest` take `drawLord:`; with it the match returns to
  `Phase.lordSelection` instead of `dayDiscussion`, and the token stays with the serving King
  until the wheel lands so the draw knows whom to leave out. `GameEngine.beginLordDraw` and
  `GameEngine.drawableLordSeats` are the two new pure rules.
- Drift schema version 4 adds `Settings.king_selection` and `Settings.narrator_extra_delay_ms`,
  with an explicit `addColumn` migration from v3.
- The narration controller holds its inter-line wait in a cancellable timer instead of an
  awaited `Future.delayed`, so a stopped or restarted night can never advance twice.

## [0.10.0] — Phase 10: polish and accessibility

### Added

- **The optional MC PIN.** Settings → Security sets a four-to-eight digit PIN. It is stored as
  a salted, 20 000-round SHA-256 digest (`rounds$salt$digest`) in the one `Settings` row — never
  the digits, never in `AppSettings`. When a PIN is set, Settings opens locked and Abort asks
  for it before discarding a round; unlocking lasts the app session, so the MC types it once.
  The match itself stays playable without it, and a damaged hash locks instead of opening.
- **Platform feedback** (`lib/core/services/feedback.dart`): a short vibration on confirmed
  dialog actions and on the phase change, plus an optional system tone. Haptics and sound are
  separate switches, and `SilentFeedback` covers both being off.
- **The wheel lands with a confirmation.** The Lord draw clicks when it stops, so a tap the MC
  did not watch still registers.
- **A real night ambience bed.** `res/raw/ambient_night.wav` is a generated 20-second seamless
  low drone, looped by the activity at 0.35 volume only while narration is on screen and the
  app is in the foreground. The existing "Ambient audio" switch now controls something.
- **Keep screen awake** is a window flag applied by the activity whenever a match is live and
  the preference is on, and released when the match ends or the app leaves.
- **Voice picker.** The speech engine now lists its installed, offline voices for the chosen
  language, and Settings → Narration lets the MC pick one (or Automatic). The choice is stored
  in `Settings.voiceId` and used for every line. A phone that exposes no voice list keeps the
  previous "best installed voice" behaviour.
- Loading states on the history list and the narration screen, with a plain label instead of a
  bare spinner.

### Changed

- `MainActivity` gained a second channel, `com.avalon.companion/host`, for the screen-awake
  flag and the ambience loop. It is a no-op everywhere else, so tests stay hermetic.
- Drift schema version 3 adds `Settings.sound_effects` and `Settings.mc_pin_hash`, with an
  explicit `addColumn` migration from v2. Existing matches and preferences survive the update.
- `crypto` is now a direct dependency for the PIN digest.

### Fixed

- The dashboard and narration app bars no longer carry a duplicate status chip, so both titles
  fit at 360 dp.
- The bottom navigation and the splash screen grow or scroll instead of overflowing at a 200%
  text scale.
- Counter steppers and the dashboard's Pause/Abort row are 48 dp high, the documented minimum.

## [0.9.0] — Phase 9: saved matches, recovery and history

### Added

- **The first Lord is drawn, not assumed.** After the night, a screen spins a wheel over the
  seats and lands on one. The draw is random on the device and the MC never chooses: the UI
  supplies the seat, the engine validates it, and later leaders still rotate from that seat in
  the usual order. Night narration ends on the wheel; the result is announced to the table and
  written to the match log as a seat, never a name.
- **Play Again** on the victory screen: a confirmation, then a brand-new match for the same
  roster and composition. Quests, votes, rejections, the drawn Lord and the accusation are all
  dropped because a new `GameState` is built from scratch; the finished match keeps its result
  and is never rewritten as abandoned.
- `lib/database/` — SQLite through Drift, implementing the master plan's PART 8 tables
  (`Games`, `Players`, `Quests`, `TeamProposals`, `GameEvents`, `Settings`) at schema version
  2. There is no character, role or allegiance column on a player: the schema has nowhere to
  put one.
- `MatchStore` (`lib/database/match_store.dart`) is the interface the session controller talks
  to; `GameRepository` implements it with transactions, so a finished match is written with its
  events in one go. Settings map through `SettingsRepository` (encode/decode are pure and
  tested without a database).
- Auto-save: every confirmed action writes the snapshot, and votes and quests also append their
  own row and a log line. Writes are chained, so a fast sequence of taps cannot land out of
  order, and a failed write is swallowed — a match at the table must never stop because a disk
  was busy. Starting a match while one is still running marks the old one abandoned instead of
  deleting it.
- Session recovery: `bootstrap()` opens the database, reads the saved preferences and looks for
  a running match before the first frame. **Continue Game** then restores the phase, quest,
  leader, proposal and roster where the table left off.
- **History** is a real list now: date, seat count, the five quest slots, how the match ended,
  the quest tally and the duration, newest first, with plain empty and error states. Abandoned
  matches stay in the list. No player name and no character ever appears.
- Settings persist across restarts, including language, narration rate and depth, volume,
  discussion length and default table size.

### Changed

- `AppSettings` moved to `lib/core/models/app_settings.dart` so the storage layer can map it
  without importing a screen-facing controller. `settings_controller.dart` re-exports it.
- Storage providers default to `null` and `bootstrap()` overrides them, so the app still plays
  a full match with no database at all (and the existing widget tests need no SQLite).
- The database schema is versioned at 2 with an explicit migration that adds the saved current
  proposal; settings are written update-then-insert because the table has no primary key.
- `sqlite3` is a dev dependency, so the schema tests run against real in-memory SQLite on the
  host instead of a mock.
- `pubspec.yaml` version `0.9.0+11`; `AppInfo.version` `0.9.0`, phase `Phase 9`.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 171 tests pass (30 new: 10 schema, 12 persistence, 4 settings, 4 history) |
| Schema tests | real in-memory SQLite: create, update-in-place, saved proposal, vote and quest rows, finished match not offered as Continue, abandonment, cascade delete, newest-first, settings upsert |
| Persistence tests | one row per match, snapshot order, vote and quest rows with counts, Play Again as a second row, restore with its row id, a match with no store, a match with every write failing |
| Privacy tests | `PRAGMA table_info('players')` has no character/role/allegiance column; the match log and the history list are searched for player names |
| `flutter build apk --debug` | built successfully (0.9.0+11) |
| Device: full match | 5 players from setup through the Lord wheel to GOOD VICTORY, writing every step to SQLite on the phone |
| Device: force-stop and relaunch | Continue Game restores the interrupted match at its phase — checked at PREPARATION, mid-vote (team kept, tally back at zero) and at QUEST 2 / 5 |
| Device: History | running match and finished match listed newest first, with quest dots, outcome and duration; no player name |
| Device: Play Again | confirmation, then a new match for the same five players; the finished row kept its Good victory instead of becoming abandoned |
| Device: settings | Filipino, force-stop, relaunch: the language survived |
| Device: abandon | Abort on a running match marked that row abandoned in SQLite (phase `preparation`) and left the finished row's `good` / `threeQuests` fields alone |
| Device: app update | reinstalling the new APK over the old one kept the saved match and the settings |

## [0.8.1] — App icon

### Changed

- The launcher icon is now the supplied Avalon artwork instead of the Flutter
  default. Generated for mdpi–xxxhdpi as adaptive, legacy and round variants,
  with the cream frame removed (Android masks the tile itself) and the art set
  on the palette navy `#04101D`.
- Icon resources are named `avalon_launcher*` rather than `ic_launcher*`, and
  `AndroidManifest.xml` sets both `android:icon` and `android:roundIcon`.
- `pubspec.yaml` version `0.8.1+10`.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 132 tests pass |
| `flutter build apk --debug` | built successfully (0.8.1+10) |
| APK contents | `aapt2` resolves the icon to `res/mipmap-anydpi-v26/avalon_launcher.xml`; packaged PNGs match the generated art |
| Device: App info | Avalon artwork, after a fresh install of 0.8.1+10 |
| Device: launcher | Avalon artwork in Suggested apps |
| Device: Recents | Avalon artwork in the task card and its header |

Note: One UI kept the old Flutter icon for `com.avalon.companion` through a
reboot, an in-place reinstall, a version bump and a resource rename, even though
the installed APK was byte-identical to the new build. Installing the same build
under a second package id showed the new icon, which proved the APK was correct
and the stale bitmap was cached per package name. A final uninstall and clean
install of `0.8.1+10` cleared it.

## [0.8.0] — Phase 8: The endgame

### Added

- Assassination screen (`/game/assassination`): after three successful quests it announces
  that Good has won the quests, sets out the three physical steps of the accusation, and
  offers exactly two outcomes — **Merlin was named** and **Merlin survived**. The app never
  asks for, stores or displays the name; `GameState.merlinIdentified` records only which
  answer the MC gave.
- One confirmation per accusation ("Record a successful assassination?" / "Record Merlin's
  escape?"), so a mis-tap cannot end a match.
- Victory screen (`/game/results`) with two treatments: gold and a shield for Good, crimson
  and a gavel for Evil. Each states the reason the match ended, the five quest slots, and a
  final summary of players, quests won and lost, rejections in the last round and match
  length. The summary counts quests and names no player.
- **New Match** resets the table and opens setup; **Return Home** leaves the finished match in
  place so the home screen offers **Review the Last Match** with the result in one line.
- Dashboard: **Begin the Accusation** at the assassination phase, **See the Result** once the
  match is over, and pause/abort hidden on a finished match.
- `GameSessionController.resolveAssassination` and `GameEngine.resolveAssassination` are the
  only way to record the accusation and are ignored outside that phase.
- 6 widget tests (`test/widget/endgame_test.dart`): all three victory paths, the two
  confirmation dialogs, replacing a finished match, and reviewing it from home.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 132 tests pass (6 endgame tests) |
| `flutter build apk --debug` | built successfully |
| Device: Evil victory | three failed quests → "Evil wins the match… Good 0 — Evil 3" → EVIL VICTORY screen, 3 lost quests, New Match / Return Home |
| Device: assassination | screen reached with the correct announcement and both outcome buttons |
| Device: Good victory | "Merlin survived" → confirm → GOOD VICTORY with summary and New Match / Return Home |
| Device: review | Return Home keeps the match; home offers Review the Last Match with the result in one line |

## [0.7.0] — Phase 7: Quest resolution

### Added

- Quest resolution screen (`/game/quest`): the approved team, independent success and fail
  card tallies, the number of cards still to count, and a live statement of whether the
  counted cards pass the quest.
- The engine decides the outcome: one fail card fails a quest, except quest 4 at seven or
  more players, where two are needed. The screen states which rule applies before the MC
  commits, and only the fail count is sent on, so success can never disagree with the total.
- **Require MC confirmation before saving**: resolving opens a summary of the counted cards
  and the result it will record; **Keep counting** returns to the tallies untouched.
- After saving, the outcome states the new score ("Good 1 — Evil 0") and where the match
  goes next: back to discussion, to the assassination after three successes, or to an
  immediate Evil victory after three failures.
- `GameSessionController.recordQuest` is the only way the UI can save a quest; it ignores
  calls outside `QuestResolution`, so a double tap cannot record twice.
- Dashboard action **Resolve the Quest** while the table is at quest resolution.
- 5 widget tests: card-total validation, miscount correction, cancelling the confirmation, a
  successful quest and a failed quest.

### Verified

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 126 tests pass (5 new) |
| `flutter build apk --debug` | built successfully |

The device pass for this phase is still outstanding: the test phone was disconnected while
the build was being installed.

## [0.6.1] — The Royal Chronicler narration voice

### Added

- Narration has a defined voice profile: British English (`en-GB`), a deeper-than-natural
  pitch and deliberate pauses between scripted lines.
- `NarrationState.pitch`, `NarrationController.setPitch` and **Voice depth** in Settings
  (0.70–1.20, default 0.92), carried through the TTS channel to `TextToSpeech.setPitch`.
- `pauseAfter` is now honoured during autoplay, so the panel waits out the beat before the
  next instruction instead of speaking back-to-back.
- Android voice selection: the same country is preferred, then quality, and only voices
  installed on the device are used; a missing regional voice falls back to any voice in the
  same language, so narration never goes silent over an accent.
- 3 controller tests for the profile, the setting and the pause.

### Fixed

- The vote-resolution dialog no longer shows a live screen behind it: the screen is frozen
  while the outcome is on screen, so a re-render cannot alter the table underneath.

### Artwork

- Seven public-domain plates are bundled in `assets/images/` (1080×1920 JPEG, quality 68,
  1.95 MB total) and the asset folder is declared in `pubspec.yaml`.
- Home, Setup, Preparation, Dashboard, Narration, Team Selection, Voting, History, Settings,
  How to Play and Splash each carry a plate behind the legibility veil; the gradient remains
  the fallback when a plate is missing.
- `CinematicBackground` drift is now one slow 24 s settle instead of an endless loop, so the
  screen holds still for the rest of a match and `pumpAndSettle` works in tests.
- `test/unit/artwork_test.dart`: every plate is bundled, a portrait JPEG, the set stays under
  2 MB, and every screen maps to a plate in the set.
- `DESIGN_SYSTEM.md` §7 lists each work, artist and Commons file page.

### Verified on device (Galaxy A36)

- Google TTS reports `currentLocale = en-GB` and speaks with `en-gb-x-gba-local`, an on-device
  British voice.
- Phase 5 and 6 walkthrough: day timer, team selection, 3/2 vote, "The team is approved",
  QUEST RESOLUTION on the dashboard with the leader token rotated.

## [0.6.0] — Phase 6: Physical voting system

### Added

- Voting screen (`/game/voting`): the proposed team, independent approve and reject tallies,
  the number of votes still to count, and a live indication of whether the current tally
  approves or rejects the team.
- Resolve is only available once every player has been counted; the engine records the vote
  once, for the whole table, and rejects partial totals.
- The outcome is stated explicitly after resolution, including the next leader's name, and
  the fifth rejection ends the match for Evil.
- `CounterStepper`: a large labelled tally with 48 dp −/+ controls, reusable for quest cards.
- 4 widget tests covering validation, miscount correction, an approved vote and a rejected
  vote.

### Changed

- `GameSessionController.recordVotes` now takes both totals, matching the engine contract.
- Dashboard phase-aware action: **Open the Vote** while the table is voting.

### Design system (foundation)

- Palette replaced with the cinematic dark-Arthurian tokens; master plan §3.2 amended. Added
  light gold, secondary text, neutral, gold overlay and artwork-veil tokens. No raw colour
  remains outside `app_colors.dart`.
- `DESIGN_SYSTEM.md` documents tokens, type, spacing, motion, the brief-to-project component
  mapping, the artwork plan and the verification checklist.
- `CinematicBackground`: optional artwork plate, legibility veil, slow drift; every
  `AvalonScreen` uses it, with the gradient as fallback.
- Reduced motion: new `app_motion.dart` and `CinematicPageTransitionsBuilder`; drift, splash
  scale and page transitions stop when the system asks for reduced motion.
- `SettingsTile` replaces the settings screen's private rows; Home and Splash get the new
  hero treatment.

## [0.5.0] — Phase 5: Day phase and team selection

### Added

- `DiscussionTimerController` and `discussionTimerProvider`: start, pause, reset and expiry
  using the discussion length from Settings.
- Phase-aware dashboard: the primary action becomes **Choose the Quest Team** at Day, the
  discussion card appears with the timer, and the proposed team is highlighted on the roster.
- Team selection screen (`/game/team-selection`): seats only, exact quest size enforced by the
  engine, and the proposal survives leaving the screen.
- 4 widget tests for the day phase, the timer, exact-size selection and recovery.

## [0.4.0] — Phase 4: Night narration engine (audio)

### Added

- On-device speech: `MainActivity.kt` exposes Android `TextToSpeech` over a MethodChannel,
  with completion, stop and error callbacks. The app speaks, and nothing else: no text is
  logged, stored or transmitted.
- `AndroidTtsService` and a `ttsServiceProvider`, so the narration controller can be tested
  with a fake engine and screens never touch a platform channel.
- Line-at-a-time narration: playing speaks the current line and advances when the voice
  finishes; pause stops mid-line; replay always speaks; next and previous stay silent unless
  playing; rate and volume come from Settings.
- Graceful voice handling: a language with no installed voice is reported under the panel,
  autoplay stops, and the text stays on screen. Switching language never silently falls
  back.
- Interruption handling: leaving the app pauses narration.
- 13 controller tests covering playback, advancing, cancelling a cut-off line, pause, replay,
  rate/volume, missing voices, silent devices and skip-to-end.

### Changed

- `TtsService` is now async and reports availability instead of throwing; `SilentTtsService`
  remains for tests and for phones with no engine.
- The narration panel's notice now comes from controller state, so a missing voice is
  explained exactly where it matters.

### Fixed

- Android build: `android/gradle/gradle-daemon-jvm.properties` was overriding the pinned
  Gradle JVM and selecting a JRE without `jlink`; the generated file is kept aside as
  `.bak` so `org.gradle.java.home` wins.

## [0.3.0] — Phase 3: Game setup and session management

### Added

- Widget tests that prove the MC can create a valid match at every supported table size
  (5–10), reach the dashboard, leave it, and continue the same session from Home.
- Widget tests for aborting a match and for backing out of preparation without creating one.
- Device verification on a Galaxy A36 (Android 17, 1080×2340) covering setup, preparation,
  dashboard and narration.

### Fixed

- The dashboard body was 0 px tall on a real device: the bottom action bar was a `Column`
  that expanded to the full screen height. It now wraps its content.
- The progress header overflowed by up to 20 px on a 360 dp wide screen; the phase badge
  flexes and ellipsises, and `StatusIndicator` truncates its label.

## [0.2.0] — Phase 2: Game engine

### Added

- `GameEngine`, a pure-Dart rule engine with an explicit state machine: `create`,
  night start/end, team selection, team proposal, vote recording, vote resolution, quest
  resolution, assassination, pause and resume.
- `GameState`, an immutable snapshot of a match: seats, composition, phase, leader seat,
  quest number, rejection count, resolved quests, current team, vote totals, pause origin,
  `merlinIdentified` and timestamps.
- `GameRuleException` with MC-readable sentences. Illegal commands throw instead of
  corrupting state: skipping phases, incomplete teams, vote totals that miss a player, more
  fail cards than team members, resolving a quest twice, and playing on after victory.
- Leader rotation after every resolved proposal, wrapping at the last seat; approved teams
  clear the rejection counter; five consecutive rejections win for evil.
- Quest 4 uses two fail cards at 7+ players and one below that; three successes lead to
  the assassination, three failures end the match.
- `GameSessionController` reduced to a thin notifier over `GameState?`, so screens can no
  longer set a phase by hand.
- 48 new tests: 43 engine cases (including every player count) and 5 privacy guards that
  scan the source for a player→character map, role assignment APIs or an assassination
  target.

### Changed

- `Player` no longer carries any match state beyond a seat and a name.
- Dashboard pauses through `togglePause`; narration starts and ends the night through the
  engine, so reopening the screen cannot rewind or double-advance the phase.

### Fixed

- Android build: keep debug symbols so AGP does not need `llvm-strip` from a full NDK,
  and pin the Gradle JVM to Android Studio's JDK so `jlink` is available.

## [0.1.0] — Phase 1: Project foundation and UI/UX

### Added

- Flutter project scaffold (`avalon_companion`) with Riverpod and GoRouter.
- Design token layer: `AppColors`, `AppText`, `Space`, `Radii`, `Motion` — the palette and
  type scale from the master plan, with Cinzel and Inter bundled as variable fonts.
- Dark-only theme with tokenised input, switch, slider, dialog, card and snackbar styling.
- Component library: `PrimaryButton`, `SecondaryButton`, `AvalonIconButton`,
  `MedievalCard`, `SectionHeader`, `QuestTracker`, `PlayerTile`, `StatusIndicator`,
  `GoldDivider`, `ConfirmationDialog`, `AvalonBottomNavigation`, `NarrationPanel`,
  `GameProgressHeader`, `EmptyState`, `ErrorState`, `LoadingState`.
- Screens: Splash, Home, Game Setup, Preparation, Dashboard, Night Narrator,
  Game History (empty state), How to Play, Settings.
- Client-side setup validation: good/evil counts against the player-count table, unique
  characters, duplicate names, and composition warnings.
- Night narration script data in English and Filipino, filtered by composition, with a
  panel that previews ordering and pacing.
- Rule tables for composition, quest sizes, quest 4 fail threshold and vote majority,
  in `game_engine/rules/avalon_tables.dart`.
- Unit tests for the tables, composition validation and narration sequence; widget tests
  for navigation, small-screen layout and the dashboard guard.

### Notes

- No player-to-character data exists anywhere in this build, by design.
- Narration audio, the state machine, persistence, team selection, voting, quest
  resolution, assassination and victory screens arrive in later phases.
- The MC PIN is shown as unavailable rather than stubbed.
