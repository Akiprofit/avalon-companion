import '../model/seat.dart';

/// A seat's name, or a plain fallback when the board has not listed it.
///
/// Every phone shows names rather than numbers wherever it can: the table
/// knows who is sitting where, and "seat 4" is only the fallback for a phone
/// that joined before the roster arrived.
String seatName(List<Seat> seats, int number) {
  for (final seat in seats) {
    if (seat.number == number) return seat.name;
  }
  return 'Seat $number';
}

/// A compact list, e.g. "Ana, Bo and Cy".
String seatNames(List<Seat> seats, Iterable<int> numbers) {
  final names = [for (final number in numbers) seatName(seats, number)];
  if (names.isEmpty) return 'no one';
  if (names.length == 1) return names.single;
  return '${names.take(names.length - 1).join(', ')} and ${names.last}';
}
