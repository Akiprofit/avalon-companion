# Multiplayer — the full table

The tablet is the host and narrator. Every player holds a phone. One match, one
room, and the tablet drives every transition.

This document is the build plan for the multiplayer flow. It extends the
existing app; it does not replace the solo game. The solo engine, narration and
every solo screen stay exactly as they are.

## 1. The shape of it

```
                 tablet (host)                          phone (player)
  ┌──────────────────────────────────┐        ┌──────────────────────────────┐
  │ GameSessionController            │        │ TableClient                  │
  │   the same engine the solo game  │        │   public snapshot            │
  │   already uses                   │        │   + its own private hand     │
  │                                  │        │                              │
  │ RoleDeal (memory only)           │        │ renders the phase:           │
  │   seat → character, never stored │        │   character, team, vote,     │
  │   never in public state          │        │   mission, accusation        │
  │                                  │        │                              │
  │ TableGameBridge                  │  wire  │ sends one action per turn    │
  │   engine ⇄ room                  │◀──────▶│   propose / vote / mission   │
  └──────────────────────────────────┘        └──────────────────────────────┘
```

The tablet already runs the whole match for the solo game. Multiplayer does not
add a second engine: it adds a **bridge** that publishes what the table may see,
sends each phone its own private hand, and feeds phone actions back into the
same controller.

## 2. The privacy boundary

This is the rule that must not bend:

| Where | May hold | Must never hold |
| --- | --- | --- |
| `GameSnapshot` (wire, `game`) | phase, leader, quest, team, votes, results, verdict | a character, an allegiance, a seat→role map |
| `SeatHand` (wire, `hand`, one seat only) | that seat's character, its own loyalty, what it may do | another seat's character, who it "knows" |
| `RoomState` / the board screen | code, address, seats, the public snapshot | the deal, a token |
| `RoleDeal` (host memory) | seat → character | a disk, a log, a history row |
| History / database | results, teams, event sentences | a character |

The deal is built when the host distributes characters, lives in the bridge's
memory for the length of the match, and dies with the room. A host restart ends
the deal; the app never writes a role anywhere. That is the same promise the
solo app makes ("roles are never stored"), kept at the table.

`table_privacy_test.dart` is updated to read the wire models rather than the
folder: a `GameSnapshot` built from a full deal must serialise no character
name, and the host bridge is the only Table Mode file allowed to import the
engine.

## 3. Wire additions

One protocol version, additive frames. An old phone ignores what it does not
know; every phone we ship understands these.

| Frame | Direction | Carries |
| --- | --- | --- |
| `game` | board → every phone | the public `GameSnapshot` |
| `hand` | board → one phone | that seat's `SeatHand` |
| `action` | phone → board | one of: propose, vote, mission, assassinate, lady, confirm |

`welcome` carries the current `game` snapshot so a phone that reconnects is
never blind. The board sends `hand` again on every reconnect.

`action` is checked against the sender's seat, derived from the socket — a phone
cannot act as another seat, and a phone that is not the King cannot propose.

## 4. Phases the tablet drives

The engine's phases are reused. The bridge maps them to the wire:

| Engine | Wire | Tablet | Phone |
| --- | --- | --- | --- |
| `preparation` | `setup` | setup, distribute | "Waiting for the host" |
| — | `dealing` | — | character card art, reveal, confirm |
| `night` | `narration` | the narration screen, exactly as in the solo game | narration line, then wait |
| `lordSelection` | `kingSelection` | wheel | "The wheel is turning" |
| `dayDiscussion` | `day` | discussion timer | who is King, quest number |
| `teamSelection` | `teamSelection` | proposal monitor | King picks the team |
| `teamVoting` | `teamVoting` | "votes are coming in" | approve / reject |
| — | `votingResult` | approve / reject tally | the tally, briefly |
| `questResolution` | `quest` | "cards are coming in" | team members: success / fail |
| — | `questResult` | result, board updates | the result |
| `lady` | `lady` | holder and uses; skip if the holder is away | the holder examines one seat |
| `assassination` | `assassination` | accusation | the Assassin picks |
| `goodVictory` / `evilVictory` | `finished` | result, history | result |

`votingResult` and `questResult` are short-lived wire phases the bridge holds
for a beat before moving on, so every phone sees the reveal together. The
engine's own state is unchanged; the bridge owns the beat.

## 5. What each phone can do

| Phase | Who | Action |
| --- | --- | --- |
| `dealing` | every seated player | `confirm` after revealing |
| `teamSelection` | the King | `propose` exactly the required number of seats |
| `teamVoting` | every seated player | `vote` approve or reject, once |
| `quest` | the approved team | `mission` success or fail, once |
| `lady` | the holder | `lady` one seat to examine |
| `assassination` | the Assassin | `assassinate` one seat |

Good players may not send `mission` with fail. A tampered phone that does is
recorded as **success** rather than dropped, so the quest can never stall on a
card the rules do not allow. An evil player may always choose success.

The Lady's peek follows the same rule: the examining seat and its loyalty ride
in that holder's `hand` alone, behind a tap, and no public frame carries them.

The card itself is held, not tapped. A phone paints only the pack's card back
until its owner holds it for three seconds; the hold fills a gold ring, the card
turns over on a Y-axis flip, shows the art, name, allegiance and one rule line
for three seconds, and hides itself again. A face-down card builds no character
name, blurb or art at all, and leaving the screen or backgrounding the app hides
a revealed card immediately. The reveal is entirely local: no frame is sent when
a card turns over.

## 6. What the tablet shows

The host dashboard keeps every solo screen it has and adds a table board:

- **Room** — code, QR, seats (already shipped).
- **The quest board** — one carved slab rather than a stack of cards. The five
  quests run along a gold path as board-game spaces, each carrying its numeral,
  the team it needs and whether it is held, lost, in play or still locked. On a
  phone the path turns down the glass instead of shrinking into a strip, so all
  five spaces stay readable. The rejection rail is forged into the board's foot:
  five connected seals, the hammer on the next position, the third seal marked,
  and the five-rejection rule stated in words.
- **The deal** — a state pill and a count only: "Cards out", "3 of 5 players have
  seen their card". Never a character name, never a seat next to a name.
- **The vote** — "3 of 5 votes in", then the tally.
- **The quest** — "2 of 3 cards in", then the result.
- **The Lady** — the holder's name and how many uses are spent. What she showed
  that holder never reaches the board; if the holder's phone is away, the board
  offers a skip that leaves the token and the use where they are.
- **The accusation** — the Assassin's pick, then the verdict.
- **The next step** — one button whose label says what it does: begin the night,
  end the night, draw the first King, choose the team. A phase the phones own
  shows their count instead ("3 of 5 votes are in"), so the MC never presses
  through a turn the table is playing.
- **The round rail** — the King, the proposed team and the live count on a
  compact slab beside the board on a tablet, beneath it on a phone.
- **The roster** — starting a match opens the composition editor, prefilled with
  the official set for the table size. Good and evil totals are checked against
  the rulebook, the start button waits for a legal set, and the set the picker
  returns is the set the deal shuffles. The editor lives in the setup feature,
  so the board still never names a character.

The tablet is also the narrator: narration controls stay exactly where they are.

## 7. Order of work

1. `RoleDeal` in the engine (the deal, and nothing else) + tests. **Done.**
2. `GameSnapshot` and `SeatHand` wire models + tests. **Done.**
3. Protocol frames and decoding + tests. **Done.**
4. Room: hold the snapshot, send hands, emit actions and seated seats + tests.
   **Done.**
5. `TableGameBridge`: engine ⇄ room, with the reveal beats + tests. **Done.**
6. Phone screens for the full loop + widget tests. **Done.**
7. Tablet table strip + widget tests. **Done.**
8. Privacy test rewritten around the wire models. **Done.**
9. Hardware run on the A36 + A32. **Next.**

`flutter analyze` is clean and the full suite (658 tests) passes. The tablet's
own tests prove the board gates the start on five seats, deals once, and prints
no character name from the deal. The roster picker is tested for the official
set, an illegal edit, a custom set reaching the deal, and a roster that stays
scrollable on a phone held sideways. The Lady of the Lake
is tested at every layer: the engine's timing, the token's movement, the bridge's
one-phone peek, the phone's picker and hidden loyalty, and the board's skip for
an away holder.

## 8. Deliberately not in this pass

- **Host restart mid-match.** The deal is memory-only by design; a host restart
  ends the match rather than restoring roles from disk.
