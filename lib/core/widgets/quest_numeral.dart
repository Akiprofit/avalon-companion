/// The roman numeral the board shows for a quest.
///
/// The five quests are numbered in the rulebook's own voice — Quest I to V —
/// and the numeral is the only label on an emblem small enough to fit a phone.
String questNumeral(int number) {
  const numerals = ['I', 'II', 'III', 'IV', 'V'];
  if (number < 1 || number > numerals.length) return '$number';
  return numerals[number - 1];
}
