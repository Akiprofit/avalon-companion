<p align="center">
  <img src="docs/icon.png" alt="Avalon Companion app icon" width="140" />
</p>

<h1 align="center">Avalon Companion</h1>

<p align="center">
  <em>The Game Master, in your pocket.</em>
</p>

<p align="center">
  <a href="https://github.com/Akiprofit/avalon-companion/releases/latest">
    <img alt="Download the Android APK" src="https://img.shields.io/badge/Download-Android%20APK-C5A15B?style=for-the-badge&logo=android&logoColor=0B0E14" />
  </a>
  <img alt="Version 1.14.2" src="https://img.shields.io/badge/version-1.14.2-0B0E14?style=for-the-badge" />
  <img alt="Offline first" src="https://img.shields.io/badge/offline-first-3D9B72?style=for-the-badge" />
</p>

**Avalon Companion** is an Android app that acts as the Game Master for
physical games of **The Resistance: Avalon**. One person — the MC — runs the
match; everyone else plays with the physical cards. The app narrates the night
in **English and Filipino**, tracks the public state of the match, and does the
arithmetic. A second mode, **Table Mode**, puts one device on the table as the
board while every other player joins from the same app on their own phone.

Outside Table Mode it never asks who holds which character, so it cannot leak
one: there is no player-to-role column in the database and no character in a
saved match. Table Mode deals the cards to the phones, and the seat→character
map lives in memory for that one match — never in a log, a history row, or a
frame the board displays.

No account. No ads. No analytics. Matches, history and settings stay in one
SQLite file on the device. The only outbound request is a check for a newer
release — once when the app opens on Wi-Fi, or when the MC taps the card.

---

## Preview

<p align="center">
  <img src="docs/previews/phone-home.png" width="220" alt="Home screen with a live match on a phone" />
  <img src="docs/previews/phone-setup.png" width="220" alt="Game setup on a phone" />
  <img src="docs/previews/phone-round-table.png" width="220" alt="The Round Table at the start of a match on a phone" />
</p>

<p align="center"><em>The MC's phone: home with a live match, setup, and the Round Table.</em></p>

<p align="center">
  <img src="docs/previews/tablet-board.png" width="860" alt="Table Mode on a tablet, showing a room code and QR code" />
</p>

<p align="center"><em>Table Mode: the tablet opens the room; each phone takes a seat.</em></p>

<p align="center"><sub>Captured from the 1.13.0 build on Android emulators — a phone and a
tablet AVD. No physical device was used for these screenshots.</sub></p>

---

## Download

The latest signed Android APK is on the
[**Releases page**](https://github.com/Akiprofit/avalon-companion/releases/latest).

- Android **7.0 and newer**
- Works offline: narrating and solo play need no network at all
- **Table Mode** needs every phone on the same Wi-Fi network; nothing leaves it
- Release build signed for installation outside the Play Store
- One APK for arm64, arm and x86_64

### Install on Android

1. Download the newest `Avalon-Companion-*.apk` from the latest release.
2. Open the downloaded APK.
3. Allow **Install unknown apps** for the browser or file manager you used.
4. Tap **Install**.
5. If Play Protect shows a warning, choose **Install anyway** — only do this if
   you trust the source.

> **Updating:** install a newer APK over the old one. Keep the same package and
> signing key. Updating keeps every saved match, the history and the settings.
> Uninstalling the app deletes them.
>
> **Updating from the app:** Home and Settings show a **Latest release** card.
> On Wi-Fi the app checks GitHub when it opens; tap **Download update** to fetch
> the APK into the app and open Android's installer. The download never uses
> mobile data, and narrating or playing solo still needs no network at all.

### Install over USB (optional)

1. Enable **Developer options → USB debugging** and connect the phone.
2. `adb devices` must list it.
3. Install or update without losing anything:

   ```bash
   adb install -r build/app/outputs/flutter-apk/app-release.apk
   ```

---

## Features

### The night, read aloud

- **42 recorded lines** — every night line and every round line exists in
  **English** and in **Filipino**, bundled inside the APK (stored uncompressed
  so `MediaPlayer` can open them)
- **The round lines are spoken too.** A team is named, a vote settles, a quest is
  recorded, the accusation opens — the phone says each of those in the chosen
  narrator's voice, at the moment it happens. One line replaces the last, a voice
  that skipped a line falls back to the phone, and a phone with neither stays
  quiet. Nothing waits on a line: the table is never blocked
- The phone's text-to-speech is the **fallback narrator**, used only for a line
  with no recording or a clip that cannot play
- **Play / pause, next, previous, replay**, in a transport row that keeps the
  line-by-line controls together, plus speed, depth and volume for the fallback
  voice; **End night** is a separate labelled action in the app bar behind a
  confirmation, so it cannot be hit while reaching for next
- **Narrator extra delay:** 0–20 seconds of silence after every line, counted
  from the moment the voice stops, so the table has time to move its cards
- **Narrator voices are packs, not files.** Import a voice as a `.zip` holding
  an `en/` folder, a `fil/` folder, or both; name it — *Voice of Dahlia* — and
  it reads the night and the round. The shipped narrator can be renamed or
  hidden, and an imported voice can be deleted again along with its recordings.
  Any line a voice did not record falls back to the phone, so a half-finished
  set still works
- A low night ambience can loop under the narration
- The screen stays on during a live match; confirmed actions tick and vibrate

### The match

- Create a match for **5–10 players** with physical cards at the table
- **Big table (11–14 players)** in Settings unlocks the house sizes for a group that
  cannot fit the official ones. It is off until asked for, and setup says plainly
  that the sizes and rosters above ten are ours, not the rulebook's — and that
  one box may not hold enough cards for them
- The **wheel** draws the first Lord; with the automatic King mode it draws the
  King of every round — never the same player twice in a row while others can
  lead, or only when the MC asks
- Discussion timer as a **ring** that starts, pauses and restarts on tap, turns
  red and clicks at 10 seconds, and double-taps at zero — no counting down with
  the phone face down
- Team proposal, then the table's vote **by seat**: tap each seat approve or
  reject once, tap again to clear it; *Resolve* waits until every seat is
  counted. Skip the vote for a house rule, where the leader's team goes straight
  to the quest
- Record the success and fail cards that come back; the engine applies the
  **quest 4 two-fail rule**, keeps the score and decides when the match is over
- **A step can be taken back.** The proposal just sent, the vote just resolved
  and the quest just recorded offer **Undo** until anything else happens. The
  previous screen returns with its counts intact, and the stored row and its log
  line go with the step — even a quest that ended the match reopens it
- **The dashboard says what to do next**, in one line under the score, for
  whichever phase the table is in
- A **two-minute clock** runs on the accusation screen: it starts with the
  screen, pauses and restarts on tap, turns red and clicks at ten seconds, and
  double-taps at zero. It blocks nothing — the outcome is recorded exactly as
  the table reached it
- The accusation records **whether Merlin was named**, never a person
- The result screen summarises the match without naming a role, and **Play
  Again** deals the same table a fresh match
- Every confirmed action is written to SQLite, so an interrupted match reopens
  with **Continue Game** at the phase, quest and roster it stopped on; home
  leads with a live-match card and keeps **New Game** as the secondary action
- The dashboard roster is a **two-column grid of seats** — number, name, leader
  crown and the current quest team — and the whole table reads at once
- **The quests** is one board: the five markers, then the team that went on each
  resolved quest, exactly as the table saw it. The same board closes the result
  screen
- **History** lists finished and abandoned matches, and a tap opens the record:
  result, quest tally, rejected proposals and the team on each quest. Seats
  only — no names, no roles. **Long-press a match to select it**, long-press or
  tap more to build a selection, then delete just those; **Select all** skips
  the match in progress, which is always kept. The list-wide clear dialog can
  still remove the oldest N or everything
- **Selection feels physical:** a long press buzzes, the card dips and lifts
  with a gold border and a springing check, the header counts the selection, and
  deleted cards collapse out of the list
- **Use the last table** on setup restores the player count and every name from
  the most recent match, still editable — names only, no roles

### At the table

- **One device is the board, every other phone is a seat.** Settings → Table
  mode → **What is this device?** marks a tablet as the board or a phone as a
  player. The board opens a room with a **six-character code** and a QR code; a
  phone joins by scanning it or typing the code, over the Wi-Fi already in the
  room. The board re-reads its own address every ten seconds while the room is
  open, so the code and the QR follow a network change, and it never advertises
  a cellular interface
- **The cards are dealt to the phones, not named on the board.** The MC picks
  the roster in the same composition editor the solo game uses, the app deals
  one character to each phone, and the board says only **Cards out** and how
  many have seen their card. The card starts face down: hold it for three
  seconds to reveal it, and it turns itself face down again
- **The whole loop runs on the phones.** Each seat confirms its card, takes a
  turn as King, proposes a team, votes in secret on the pack's own vote card and
  plays a mission card — Success for Good, Fail for Evil. The Assassin makes the
  final pick. Every transition is validated on the board and every phone follows
  it without a refresh; a phone that drops out gets its seat and its card back
- **The board is a quest board.** Five emblems on one gold path, the live quest
  in the heavier gold frame, the five-rejection rail forged into the foot, the
  team that went on every resolved quest, a crown announcement whenever the King
  moves, and **TEAM APPROVED** or **TEAM REJECTED** when the last vote lands
- **The narrator lives under the board.** The whole night — play, pause,
  previous, next, replay, finish, language, speed and delay — expands from a
  dock along the bottom without covering a quest, and it is the same controller
  as the solo night screen
- **The Lady of the Lake is optional**, off by default and switched on in the
  roster picker: after quests II, III and IV her holder examines one player,
  then the token passes to that player. The holder and the three uses are
  public; the loyalty is not, and only the examiner's phone sees it
- **The deal leaves no trace.** The seat→character map lives in the host's
  memory for one match, never on disk, in a log, a history row or a public
  frame. A privacy test proves `role_deal.dart` is the only file in `lib/` that
  can hold it

### The manual

- **How to Play is the actual game**, not a help page for the app: seating and
  dealing, every character, the night in order, the round loop, the team size
  for every official player count, and the rules that decide close games — a
  strict majority, five rejected proposals, quest 4 needing two fails, and the
  final accusation
- **It says who does what.** The table plays the cards; the MC follows the same
  page to know which app action comes next, from **Begin the match** to
  **See the Result**
- The manual never maps a role to a seat, and it says plainly why: solo play
  never tells the app which card a player holds, and Table Mode's deal is never
  printed anywhere the table can read it

### Settings and table tools

- **What is this device?** — solo companion, **the board**, or **a player
  phone**. The choice only decides which Table Mode entry Home offers, so a
  device that never plays at the table behaves exactly as it always did
- **Latest release** — Home and Settings check GitHub once when the app opens
  on Wi-Fi, and the card's button checks again on any connection. A newer
  release downloads into the app on Wi-Fi, shows its progress, and hands the
  APK to Android's installer; mobile data never carries it
- **MC PIN** locks Settings and Abort behind a salted digest — a lock on the
  table, not encryption — while the match stays playable without it
- **Language:** English or Filipino, switchable at any time; changing it never
  restarts a match
- **Fallback voice:** speed, depth and volume for the text-to-speech narrator
- **Extra delay after each line:** 0–20 seconds, also settable during a match
- **Automatic narration** and **ambient audio** beneath it
- **King selection mode:** automatic every round, or only when the MC asks
- **Team approval vote** on or off
- **Big table (11–14 players)** — off by default, for a table that needs more seats
  than the rulebook allows; the house sizes are labelled as such everywhere they
  appear
- **Default player count** and **discussion timer** length
- **Keep screen awake**, **confirmation dialogs**, **haptic feedback** and
  **sound effects**
- A match in progress and every setting survive a restart

### Designed for Android

- **Tablet support:** outside Table Mode, the same layout everywhere, centred in
  a 600 dp reading column on a wide screen — no stretched cards, no second
  layout to learn, and the glass beside the column scrolls the page like the
  list does. Table Mode is the exception: the board takes the whole glass, with
  the round beside the quests on a wide screen and under them on a narrow one
- Survives a **200% text scale**; honours Android's **reduced-motion** setting
- Every control is at least **48 dp** tall
- Safe areas, keyboard-aware setup form, and the system Back button are handled
- Adaptive launcher icon that fits circular, rounded and squircle masks

### Private by default

- In solo play there is **no player-to-character mapping, ever**. Table Mode
  deals a card to each phone, but only the host holds the map, in memory, for
  that one match — it is never stored
- Assassination records an outcome, not a person
- No account, no analytics, no ads, no cloud sync, no server. The one outbound
  request is the release check against GitHub
- Table Mode talks only to the devices at your table, over your own Wi-Fi
- Everything the app keeps stays on the device, in a single SQLite file
- Saved matches store the roster, the public state and the outcome — including
  the seats that went on each resolved quest, which the whole table already saw.
  There is no character, role or allegiance column on a player, so the history
  screen has nothing to leak

---

## Tech stack

- **Flutter** stable (developed against Flutter 3.50 / Dart 3.14)
- **Riverpod** for state
- **Drift + SQLite** for matches, history and settings (schema v9)
- **go_router** for navigation
- **Kotlin MethodChannel + `MediaPlayer`** for the recorded narrator
  (`com.avalon.companion/clips`); **flutter_tts** as the fallback voice
- **Kotlin MethodChannel + `archive`** for importing a voice
  (`com.avalon.companion/voices`): the system file picker hands over a zip,
  which is unpacked on the device — nothing is uploaded
- **WebSocket over the room's own Wi-Fi** for Table Mode — a `dart:io` host
  server and UDP discovery, with in-app QR scanning — plus a Kotlin bridge that
  hands a downloaded update to Android's installer
- Narrating and solo play need no network at all; Table Mode uses only the
  table's Wi-Fi, and the release check is the app's one outbound request

Rules live in `lib/game_engine/` as pure Dart. No Flutter import is allowed
there, which is what makes the rule tests fast and the rules independently
verifiable.

Storage lives in `lib/database/`. The session controller talks to the
`MatchStore` interface, never to Drift, so the live match is testable with a
fake and still runs on a device where the database file cannot be opened —
persistence is a side effect, never a dependency.

---

## Run locally

Requirements:

- Flutter stable
- Android SDK with JDK 17 or newer
- A connected Android device or emulator

```bash
flutter pub get
flutter run
```

## Verify

```bash
flutter analyze
flutter test
flutter test integration_test -d <device-id>   # real app on a phone, real database
flutter test integration_test/clip_playback_test.dart -d <device-id>  # narrator audio decodes
```

The device run installs a debug build and Flutter uninstalls it afterwards, so
the phone's saved matches do not survive it. Debug builds are signed with the
release key when `android/key.properties` exists, which lets them install over
the release app in the first place.

---

## Build the Android app

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

The signed APK is written to:

```text
build/app/outputs/flutter-apk/app-release.apk
```

About 92 MB — the Flutter engine for arm64, arm and x86_64, stripped, plus the
42 narrator recordings and the print pack's card art. The build strips the
engine libraries with the NDK pinned in `android/app/build.gradle.kts`
(`ndkVersion`); without that NDK the strip step fails the build. On a machine
that has no NDK, set `AVALON_KEEP_SYMBOLS=1` to skip stripping instead — the
APK grows to about 500 MB and is only for local testing. Stop the Gradle daemon
after changing the variable (`android\gradlew.bat --stop`), or it keeps the old
environment.

### Release build

Release signing is configured through `android/key.properties`, which is
intentionally excluded from Git along with the keystore. The file points at a
keystore outside the repository:

```properties
storePassword=…
keyPassword=…
keyAlias=avalon
storeFile=C:/Users/<you>/.avalon/avalon-release.jks
```

Without it Gradle falls back to the debug key, which still installs for testing
but cannot be published or updated over an install signed with the real key.

> Keep the keystore and its passwords backed up. Android refuses an update
> signed with a different key, so losing them means a new package identity.

### Check the signature and alignment

```powershell
$bt = "$env:LOCALAPPDATA\Android\Sdk\build-tools\36.0.0"
& "$bt\zipalign.exe" -c -p 4 build\app\outputs\flutter-apk\app-release.apk
& "$bt\apksigner.bat" verify --print-certs build\app\outputs\flutter-apk\app-release.apk
```

`zipalign -c` is silent and exits 0 when the APK is aligned; `apksigner verify`
prints the signer.

---

## Project structure

```text
lib/
  app/                 bootstrap, MaterialApp, router, splash
  core/                theme tokens, constants, shared components, app settings model
  database/            Drift schema, repositories, storage providers
  features/            home, setup, preparation, narration, dashboard, history,
                       settings, table mode
  game_engine/         models, rule tables, session controller
  narration_engine/    script data, narration controller, recorded clips, TTS fallback
assets/
  audio/narration/     the narrator bundled with the app: Dahlia voices/en and /fil,
                       one MP3 per night line (see its README)
  audio/voices/        extra bundled voices, one folder per voice (see its README)
  images/              the seven public-domain environment plates
  images/cards/        the print pack's card art, re-encoded to WebP
test/
  database/            the real schema, against in-memory SQLite
  unit/                rule tables, engine, privacy guards, narration, persistence, settings
  support/             in-memory match store and other fakes
  widget/              navigation, layout, tablet sizes and flow gates
integration_test/      on-device run of the real app against the real database
tool/                  make_icons.ps1, which regenerates every launcher and splash PNG
docs/icon.png          the app icon used by this README
docs/previews/         the screenshots used by this README
```

---

## Status

**v1.14.2** - Updates that install, and only for this phone. The "Update failed"
card came from the Android host reading the APK path from a map key while the
app sends it as a plain string, so the installer was never called. The path is
now passed through: Android asks once to allow installs from Avalon Companion,
then **Open installer** opens the system installer. Releases now ship per-ABI
APKs (`-arm64-v8a`, `-armeabi-v7a`, `-x86_64`), and the app downloads only the
split for the phone's own processor instead of one universal file holding
every architecture; older universal releases still update, and a split built
for another processor is never offered. No saved matches, history or settings
change.

**v1.14.1** - A cleaner Home header. The ring seal that stretched across the top
of Home and overlapped the wordmark is gone. Home now opens straight from its
top margin to **AVALON** / **COMPANION**, and the unused seal widget was
removed. No other screen, saved match or setting changes.

**v1.14.0** — Ember Ring opening. Screen 01 is now the approved 4.3-second opening:
gold embers rise on the dark stage while a ring draws itself, flashes, and opens
like an iris onto the Avalon lake; the shield crest, **AVALON**, **COMPANION**, the
hairline rule and the tagline settle, then the lockup fades and hands over to Home
at 4.0 seconds. It paints with the app's own colour, type and spacing tokens,
Cinzel and Inter, and `avalon.jpg`, scales down on small phones and short landscape
screens, and shows the settled lockup for 1.4 seconds before Home when reduced
motion is on. No saved matches, history or settings change.

**v1.13.0** — One app, a quest board, and the full table. Virtual Avalon is archived: the board
lives in this APK again, and Settings → Table mode decides whether a device is the board or a
player phone. A tablet starts the match, deals a card to each phone, and drives the night; the
phones reveal, propose, vote, play a mission card and make the Assassin's pick, with every
transition validated on the board. The match screen is one carved quest board, a new King is
announced as a table event, the vote verdict is called out, and the narrator rides in a dock
beneath the board. The Lady of the Lake is an optional token. A private card is held for three
seconds to reveal it, vote and mission cards are the print pack's own art, and Home and Settings
can offer and fetch the next release inside the app.

**v1.11.0** — At the table. Table Mode Phase 1: one device opens a room with a six-character code
and a QR code, and every phone joins, takes a seat and reconnects to it. The board lists who is
seated; in that phase the characters stayed on the physical cards.

**v1.10.1** — Signed, dated. The About panel now credits the person who built the app, and the
version line is the version alone: the "Phase 12" suffix it carried since 1.0.0 is gone, because it
told a player nothing and had been stale for ten releases.

**v1.10.0** — The big table. Avalon stops at ten players and the app stopped there with it, which
left a table of eleven with nowhere to go. Settings → Game → **Big table** now unlocks eleven to
fourteen seats. It is off on a fresh install and off for every upgrade, and both setup and the
manual say plainly that those sizes, their rosters and their quest teams are a house rule — the
How to Play table still lists only the official counts. A fifth Evil seat is a Minion of Mordred,
and the app warns that one box may not hold enough cards for the larger tables.

**v1.9.0** — The round, spoken. The phone no longer goes quiet between quests. Seven recorded
lines play themselves at the moments the table reaches them: the team named, the vote approved or
rejected, a warning when one more rejection hands the match to Evil, the quest recorded, the
accusation opened. Each line takes the narrator's recording first and the phone's voice only for
what that voice did not record, and nothing waits on a line.

**v1.8.4** - Two minutes. The accusation now has a clock. It starts as soon as
the screen opens, so the MC never has to touch the phone during an accusation;
the ring pauses and resumes it, and one button gives the table another two
minutes. The last ten seconds turn red and click, and zero double-taps. When it
runs out it says so and changes nothing else - the outcome is still recorded
exactly as the table decided it.

**v1.8.3** - No halo. The gold buttons no longer cast a glow: against the
photographic plates it could not be seen, so it was decoration doing no work.
What is left is the face itself — a vertical gold gradient, a hairline where the
edge turns, a catch of light along the top, and a press that sinks it a hair.
Dialogs now end in those same buttons — one dominant action and one quiet way
out, stacked — instead of link-like text.

**v1.8.2** — Struck gold. Every button in the app now shares one face: a
gold gradient lit from above, a hairline along the edge, a catch of light
across the top, and a press that
sinks it a hair under the thumb. The outline action is filled rather than
hollow, and the destructive one matches in red. Buttons are taller (56) with
softer corners, so they are easier to hit at a table.

**v1.8.1** — The undo bar leaves. A bar shown just before a route change
never started its own clock, so "Quest team sent to the vote" with **Undo**
stayed over the vote count for the rest of the quest. It now closes itself
after eight seconds, and the same clock covers every other bar in the app.

**v1.8.0** — Hear it before you pick it. Every narrator in
**Settings → Narrator voice** now has a play button that speaks its first
night line in the table's language, so Dahlia and Okley can be compared by ear
before a match. Closing the list stops the sample.

**v1.7.2** — Okley. A second narrator ships inside the APK: all 14 night
lines in English and Filipino, selectable in **Settings → Narrator voice**.
Dahlia stays the default. A test now fails if a bundled voice folder is left
out of `pubspec.yaml`, because an unlisted folder plays nothing at all.

**v1.7.1** — Dahlia's folder. The narrator's recordings now ship in
`assets/audio/narration/Dahlia voices/`, the built-in voice is listed as
**Dahlia**, and the native player encodes the folder name Flutter writes into
the APK, so narration inside a folder with a space still plays.

The signed **1.7.1+25** APK (64.0 MB) is installed on the same Galaxy A36 and
opened, with the device gate passing on the encoded path.

**v1.7.0** — Table safety. The proposal, the vote result and the quest result
can each be undone until anything else happens in the match, restoring the
previous screen and deleting the stored row with its log line; a quest that
ended the match reopens it. The dashboard also names the next table action for
the current phase, so a first-time MC never has to guess.

The signed **1.7.0+24** APK (64.0 MB) was built, installed on the same Galaxy A36
and opened; all three integration tests pass there. It is published as
[**v1.7.0**](https://github.com/Akiprofit/avalon-companion/releases/tag/v1.7.0).

**v1.6.0** — The manual. **How to Play** now teaches Avalon itself: the deal,
the characters, the night order, the round loop, every team size from five to
ten players, the rules that catch groups out, the accusation and both victory
paths, with the MC's app action marked at each step.

The signed **1.6.0+23** APK (63.9 MB) was built, installed over 1.4.0 on a
Galaxy A36, and opened on the phone; all three integration tests pass there and
the manual scrolls from the opening to **At the table**. It is published as
[**v1.6.0**](https://github.com/Akiprofit/avalon-companion/releases/tag/v1.6.0);
1.5.0's voice packs ship in the same APK.

**v1.5.0** — Narrator voices. The night can be read by a voice the MC adds,
not only the one that ships: import a zip of recordings, name it, hide the
shipped voice, delete an added one. A pack covers the lines it has and falls
back to the phone for the rest, line by line.

**v1.4.0** — History selection. Long-press a finished or abandoned match to
buzz, select it and delete it with others; select-all never includes the match
in progress. Selection, deletion and the list's arrival are animated, and the
About panel now reports the real version.

**v1.3.1** — Device-pass fixes. The night title fits beside **End night**, and
an unfinished match's record no longer says the match ended.

**v1.3.0** — UI/UX pass. Nine table-side changes: vote by seat,
the discussion ring, separated night controls, one quest board, a two-column
roster grid, a live-match home hero, a history detail sheet, **Use the last
table**, and real empty states. No rule, engine or stored value changed.

**v1.2.0** — Tablet layout. The `AvalonScreen` shell bounds the body to a
600 dp column and centres it, and bottom action bars keep the same width, so a
tablet shows the phone UI in the middle of the glass instead of stretching every
card and line of text. Covered at 800×1280 and 1280×800 in widget tests. No
physical tablet was available.

**v1.1.0** — Recorded narrator and past quest teams. The night is read by the
recordings made for the app — 14 lines in English, 14 in Filipino — instead of
the phone's voice, and every resolved quest keeps the team that went on it.
Drift schema v6 adds `games.questTeams`; a match finished before this build
shows its quest results but not its teams.

**v1.0.0** — The first signed release: 5–10 players, the narrated night, the
wheel and King selection, the discussion timer, team proposal and vote, quest
resolution and the 4th-quest two-fail rule, assassination outcome, results,
history, resume, settings and the MC PIN.

Every release is verified by `flutter analyze` and the full test suite - **700
tests** as of 1.14.2. Device passes, where one was run, are recorded beside each
release in [`CHANGELOG.md`](CHANGELOG.md); 1.13.0 records that its update flow was
not walked on a device, and 1.14.0, 1.14.1 and 1.14.2 record that no phone was
attached. The screenshots above were taken on Android emulators,
not a physical phone or tablet. Tablet sizes are covered by widget tests.
See [`DEVELOPMENT_PLAN.md`](DEVELOPMENT_PLAN.md) for the phase table,
[`DESIGN_SYSTEM.md`](DESIGN_SYSTEM.md) for the visual system and
[`CHANGELOG.md`](CHANGELOG.md) for what has shipped.

---

## FAQ

<details>
<summary><strong>Do I still need the physical game?</strong></summary>

In solo mode, yes: the game's cards and tokens stay on the table, because the
app is the Game Master and never replaces a card. Table Mode is the exception —
it deals a character to each phone and puts the vote and mission cards on the
glass, so that mode needs only the phones. Either way this is a companion, not a
copy of the game.

</details>

<details>
<summary><strong>Does it need an internet connection?</strong></summary>

No — not to play. Solo play never opens a socket. Table Mode uses the Wi-Fi
already in the room and sends nothing beyond the seats, names and connection
state on that network. When the phone is on Wi-Fi the app asks GitHub once
whether a newer release exists; that request says nothing about you or your
matches, no APK downloads unless you tap it, and mobile data never carries the
download.

</details>

<details>
<summary><strong>Does the app know who Merlin is?</strong></summary>

In solo mode, no — it never asks for a character, there is no role column in the
database, and history stores seats and outcomes only. Table Mode has to know in
order to deal: the host holds the seat→character map in memory for one match,
and it is never written to disk, a log, a history row or a frame the board
shows. The board displays only **Cards out** and how many players have seen
their card.

</details>

<details>
<summary><strong>How many players does it support?</strong></summary>

Five to ten, the official sizes. Settings → Game → **Big table (11–14 players)**
unlocks the house sizes; it is off by default, and both setup and the manual say
that those rosters and quest teams are not from the rulebook, and that one box
may not hold enough cards.

</details>

<details>
<summary><strong>Which Android versions are supported?</strong></summary>

Android 7.0 (API 24) and newer. There is no iOS build; the app is Android only.

</details>

<details>
<summary><strong>Can players join a Table Mode room from an iPhone?</strong></summary>

No. Every seat is the same Android app, so a player on another platform cannot
take a seat. Play solo with the physical cards instead, or lend an Android phone
for that seat.

</details>

<details>
<summary><strong>Why does it ask for camera and internet permissions?</strong></summary>

The camera reads the board's QR code on **Join a Game**, and `INTERNET` with
`ACCESS_NETWORK_STATE` is what lets the board and the phones talk over your own
Wi-Fi and lets the release card check GitHub. `REQUEST_INSTALL_PACKAGES` is what
lets the app hand a downloaded update to Android's installer. A device without a
camera can still install, and solo play uses none of them except the release
check.

</details>

<details>
<summary><strong>Is it free? Is there an account?</strong></summary>

Yes, free under the MIT licence. No account, no ads, no purchases, no
subscription, no analytics.

</details>

<details>
<summary><strong>What happens to my saved matches when I update or uninstall?</strong></summary>

Updating means installing a newer APK over the old one, or letting the app
fetch it: matches, history and settings are kept. Uninstalling deletes them,
because everything lives in one SQLite file on the device and nowhere else.

</details>

<details>
<summary><strong>Is this an official Avalon product?</strong></summary>

No. It is an unofficial, fan-made companion for *The Resistance: Avalon*, and it
is not affiliated with or endorsed by the game's publisher.

</details>

---

## License

MIT — see [`LICENSE`](LICENSE). Use it, change it, ship it; keep the copyright
notice.

The bundled paintings are public domain (their artists died more than 70 years
ago) and were sourced from Wikimedia Commons; `DESIGN_SYSTEM.md` §7 credits
them. The fonts are under the SIL Open Font License.

## Credits

Typography: **Cinzel** by Natanael Gama and **Inter** by Rasmus Andersson, both
under the SIL Open Font License. See `assets/fonts/OFL-Cinzel.txt` and
`assets/fonts/OFL-Inter.txt`.

The app is an unofficial fan-made companion: not affiliated with or endorsed by
the publisher of *The Resistance: Avalon*, and the Avalon name is used only to
describe what the app accompanies.

Built for tables that would rather argue about the quest than do the bookkeeping.
