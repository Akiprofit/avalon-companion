/// What each character does, in one sentence, for that seat's own card only.
///
/// The wording follows the rulebook and the "Know the characters" page of the
/// manual. It is keyed by label like [cardArtFor], never by seat, and it is
/// only ever built once the player has held the card long enough to turn it
/// over — so a face-down card carries no role text at all.
library;

/// The rulebook line for [character], or null when the label is not one of the
/// eight dealt roles.
String? characterBlurbFor(String character) => switch (character) {
  'Merlin' =>
    'You see every evil player except Mordred. Steer the table without '
        'being seen, because the Assassin gets one shot at you.',
  'Percival' =>
    'You see Merlin — and Morgana, when she is in play — but never which '
        'of them is which.',
  'Loyal Servant of Arthur' =>
    'No secret knowledge. Discuss, vote, and keep every quest clean.',
  'Assassin' =>
    'At the end you name Merlin. A correct name wins the match for Evil, '
        'even after three successful quests.',
  'Morgana' =>
    'You appear to Percival as a second possible Merlin, splitting his '
        'certainty.',
  'Mordred' => 'Merlin cannot see you. Stay hidden and guide the table wrong.',
  'Minion of Mordred' =>
    'You know the other minions except Oberon. Fail quests without being '
        'caught.',
  'Oberon' =>
    'You work alone: the other minions do not know you, and you do not '
        'know them.',
  _ => null,
};
