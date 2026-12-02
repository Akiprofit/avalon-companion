/// The card art for each character label, and the back of a card.
///
/// The mapping is by **label**, never by seat: a phone holds its own label and
/// nothing else, so this table cannot reveal who holds what. The images are the
/// print pack in `docs/incoming/Avalon Characters/`, re-encoded to WebP at the
/// pack's own 750 x 1050 so a card is crisp on a high-density phone without
/// shipping the 16 MB of PNGs.
library;

/// The card back, for the moments before a card is turned over.
const String cardBackArt = 'assets/images/cards/card-back.webp';

/// The backs of the two dealt cards a phone plays from.
const String voteBackArt = 'assets/images/cards/vote-back.webp';
const String missionBackArt = 'assets/images/cards/mission-back.webp';

/// The faces a phone may play. Votes are secret until the tally; mission cards
/// are secret until the quest resolves. Only the holder ever sees these.
const String voteApproveArt = 'assets/images/cards/vote-approve.webp';
const String voteRejectArt = 'assets/images/cards/vote-reject.webp';
const String missionSuccessArt = 'assets/images/cards/mission-success.webp';
const String missionFailArt = 'assets/images/cards/mission-fail.webp';

/// The art for [character], or null when the label is not one of ours.
///
/// [character] is a seat's own character label — "Merlin", "Loyal Servant of
/// Arthur" — so the table is keyed by the same English the narration uses.
String? cardArtFor(String character) => switch (character) {
  'Merlin' => 'assets/images/cards/merlin.webp',
  'Percival' => 'assets/images/cards/percival.webp',
  'Loyal Servant of Arthur' => 'assets/images/cards/loyal-servant.webp',
  'Assassin' => 'assets/images/cards/assassin.webp',
  'Morgana' => 'assets/images/cards/morgana.webp',
  'Mordred' => 'assets/images/cards/mordred.webp',
  'Minion of Mordred' => 'assets/images/cards/minion-of-mordred.webp',
  'Oberon' => 'assets/images/cards/oberon.webp',
  'Lady of the Lake' => 'assets/images/cards/lady-of-the-lake.webp',
  _ => null,
};
