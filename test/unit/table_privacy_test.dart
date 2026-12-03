import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:avalon_companion/core/constants/app_info.dart';

/// The privacy rule, as it stands now that a match is played over the wire.
///
/// The deal is real: one seat holds one character. The boundary is no longer
/// "Table Mode never sees a character" — it is narrower and testable:
///
/// - only the bridge may name a character, a role or an allegiance;
/// - only the bridge, the controller (which wires the engine in), the quest
///   strip (one display enum) and the vote widgets (the public rule table) may
///   import the engine at all;
/// - the public snapshot has no field for a role, and the board screen cannot
///   read a hand;
/// - a hand is sent to one seat, never broadcast.
///
/// These checks read the source, so a later commit that quietly adds a role to
/// a broadcast frame fails here instead of shipping.
void main() {
  final tableMode = Directory('lib/features/table_mode');

  List<File> dartFilesIn(Directory directory) => directory
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'))
      .toList();

  /// Source with comments removed, so prose that explains the absence of a
  /// character is not mistaken for the presence of one.
  String codeOf(File file) {
    final source = file.readAsStringSync();
    final withoutBlocks = source.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
    return withoutBlocks
        .split(RegExp(r'\r?\n'))
        .map((line) => line.replaceAll(RegExp(r'//.*$'), ''))
        .join('\n');
  }

  /// Normalises Windows separators so the rules read the same everywhere.
  String pathOf(File file) => file.path.replaceAll(r'\', '/');

  test('only the bridge names a character type or a role map', () {
    // Copy may say "Merlin" (the Assassin's screen has to); what no other file
    // may do is touch the engine's character type or the deal itself.
    final forbidden = RegExp(
      r'\b(Character\.|RoleDeal|Allegiance|loyalServant|minionOfMordred|'
      r'roleFor|allegianceFor|seatOf|merlinSeat|assassinSeat)\b',
    );
    const allowed = 'lib/features/table_mode/host/table_game_bridge.dart';

    for (final file in dartFilesIn(tableMode)) {
      if (pathOf(file).endsWith(allowed)) continue;
      expect(
        forbidden.hasMatch(codeOf(file)),
        isFalse,
        reason: '${file.path} names a character, a role or an allegiance.',
      );
    }
  });

  test('the engine is imported only where the match is wired in', () {
    const allowed = {
      'lib/features/table_mode/host/table_game_bridge.dart',
      'lib/features/table_mode/host/table_host_controller.dart',
      'lib/features/table_mode/widgets/table_quest_strip.dart',
      // The board's quest path draws the same five display states as the
      // strip, so it reads the same display enum and nothing else.
      'lib/features/table_mode/widgets/table_quest_path.dart',
      // The vote track prints the official five rejection positions, so it
      // reads the rule table's limit rather than keeping a second copy of it.
      'lib/features/table_mode/widgets/table_vote_track.dart',
      // The vote banner calls the verdict with the engine's own majority rule,
      // so the words on the glass cannot disagree with the match.
      'lib/features/table_mode/widgets/table_vote_banner.dart',
    };

    for (final file in dartFilesIn(tableMode)) {
      final source = codeOf(file);
      if (!source.contains('game_engine')) continue;
      expect(
        allowed.any(pathOf(file).endsWith),
        isTrue,
        reason: '${file.path} reaches into the match engine.',
      );
    }

    // The strip may read the quest display enum and nothing else.
    final strip = codeOf(
      File('lib/features/table_mode/widgets/table_quest_strip.dart'),
    );
    final engineImports = RegExp(r"import '[^']*game_engine[^']*';")
        .allMatches(strip)
        .map((match) => match[0]!)
        .toList();
    expect(engineImports, hasLength(1));
    expect(engineImports.single, contains('quest_slot.dart'));

    // The board's path reads the same display enum, and nothing else.
    final path = codeOf(
      File('lib/features/table_mode/widgets/table_quest_path.dart'),
    );
    final pathImports = RegExp(r"import '[^']*game_engine[^']*';")
        .allMatches(path)
        .map((match) => match[0]!)
        .toList();
    expect(pathImports, hasLength(1));
    expect(pathImports.single, contains('quest_slot.dart'));

    // The vote track may read the rule table and nothing else: no match state,
    // no role and no deal.
    final track = codeOf(
      File('lib/features/table_mode/widgets/table_vote_track.dart'),
    );
    final trackImports = RegExp(r"import '[^']*game_engine[^']*';")
        .allMatches(track)
        .map((match) => match[0]!)
        .toList();
    expect(trackImports, hasLength(1));
    expect(trackImports.single, contains('avalon_tables.dart'));

    // The vote banner reads the same majority rule, and nothing else.
    final banner = codeOf(
      File('lib/features/table_mode/widgets/table_vote_banner.dart'),
    );
    final bannerImports = RegExp(r"import '[^']*game_engine[^']*';")
        .allMatches(banner)
        .map((match) => match[0]!)
        .toList();
    expect(bannerImports, hasLength(1));
    expect(bannerImports.single, contains('avalon_tables.dart'));
  });

  test('the public snapshot has no field for a role', () {
    final source = codeOf(
      File('lib/features/table_mode/model/game_snapshot.dart'),
    );

    for (final forbidden in [
      'character',
      'allegiance',
      'roleFor',
      'seatRole',
      'RoleDeal',
      'SeatHand',
    ]) {
      expect(
        source.contains(forbidden),
        isFalse,
        reason: 'GameSnapshot must not carry "$forbidden".',
      );
    }
  });

  test('only a seat hand carries a character', () {
    final hand = codeOf(File('lib/features/table_mode/model/seat_hand.dart'));
    expect(hand.contains("'character'"), isTrue);

    final wireModels = dartFilesIn(
      Directory('lib/features/table_mode/model'),
    ).where((file) => !pathOf(file).endsWith('seat_hand.dart'));

    for (final file in wireModels) {
      expect(
        codeOf(file).contains("'character'"),
        isFalse,
        reason: '${file.path} puts a character on a shared frame.',
      );
    }
  });

  test('the board cannot read a hand or a deal', () {
    for (final path in [
      'lib/features/table_mode/screens/table_host_screen.dart',
      'lib/features/table_mode/host/table_host_controller.dart',
    ]) {
      final source = codeOf(File(path));
      for (final forbidden in [
        'SeatHand',
        'RoleDeal',
        'roleFor',
        'allegianceFor',
        'hand.character',
      ]) {
        expect(
          source.contains(forbidden),
          isFalse,
          reason: '$path must not see "$forbidden".',
        );
      }
    }
  });

  test('the board screen renders the public projection, never a token', () {
    final source = codeOf(
      File('lib/features/table_mode/screens/table_host_screen.dart'),
    );

    expect(source.contains('RoomState'), isTrue);
    for (final forbidden in ['TableSession', 'token', 'connectionId']) {
      expect(
        source.contains(forbidden),
        isFalse,
        reason: 'the board screen must not see "$forbidden".',
      );
    }
  });

  test('the pure layer has no Flutter import, so it runs without a binding', () {
    final pure = <File>[
      ...dartFilesIn(Directory('lib/features/table_mode/model')),
      ...dartFilesIn(Directory('lib/features/table_mode/protocol')),
      File('lib/features/table_mode/host/table_session.dart'),
      File('lib/features/table_mode/host/table_room.dart'),
      File('lib/features/table_mode/player/table_client.dart'),
    ];

    expect(pure, isNotEmpty);
    for (final file in pure) {
      expect(
        codeOf(file).contains('package:flutter'),
        isFalse,
        reason: '${file.path} is not pure Dart.',
      );
    }
  });

  test('GameState gained no Table Mode field', () {
    final source = codeOf(File('lib/game_engine/models/game_state.dart'));

    for (final forbidden in [
      'tableRole',
      'seatToken',
      'roomCode',
      'deviceToken',
      'tableSession',
    ]) {
      expect(
        source.contains(forbidden),
        isFalse,
        reason: 'GameState must not learn "$forbidden".',
      );
    }
  });

  test('a seat serialises exactly three public facts', () {
    final source = codeOf(File('lib/features/table_mode/model/seat.dart'));
    final keys = RegExp(r"'(\w+)':").allMatches(source).map((m) => m[1]).toList();

    expect(keys, ['seat', 'name', 'connected']);
  });

  test('the About copy admits the local network instead of claiming none', () {
    // The app used to say it "works entirely offline". Table Mode makes that a
    // lie the moment a player reads it next to a "Join a Game" button, and the
    // honest sentence is the one that says what leaves the device: nothing.
    expect(AppInfo.privacy.contains('Table Mode'), isTrue);
    expect(AppInfo.privacy.contains('entirely offline'), isFalse);
    expect(AppInfo.privacy.contains('Wi-Fi'), isTrue);
  });

  test('Table Mode opens no network when it is not asked to', () {
    final source = codeOf(
      File('lib/features/table_mode/table_mode_providers.dart'),
    );

    // The only network construct in the provider file is the camera builder's
    // import of mobile_scanner; nothing binds a socket at provider creation.
    expect(source.contains('WebSocket'), isFalse);
    expect(source.contains('RawDatagramSocket'), isFalse);
    expect(source.contains('HttpServer'), isFalse);
  });
}
