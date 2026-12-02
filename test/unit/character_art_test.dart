import 'dart:io';

import 'package:avalon_companion/features/table_mode/model/character_art.dart';
import 'package:avalon_companion/game_engine/models/character.dart';
import 'package:flutter_test/flutter_test.dart';

/// The phone's card is the pack's own art, so every character the engine can
/// deal must have a file behind its label. A new character without art fails
/// here rather than showing a blank card at the table.
void main() {
  test('every character the engine can deal has card art on disk', () {
    for (final character in Character.values) {
      final art = cardArtFor(character.label);
      expect(art, isNotNull, reason: '${character.label} has no card art');
      expect(
        File(art!).existsSync(),
        isTrue,
        reason: '${character.label} points at $art, which is not in the bundle',
      );
    }
  });

  test('the art is one distinct file per character', () {
    final art = {
      for (final character in Character.values) cardArtFor(character.label),
    };
    expect(art, hasLength(Character.values.length));
  });

  test('the card back is bundled', () {
    expect(File(cardBackArt).existsSync(), isTrue);
  });

  test('every vote and mission card is bundled', () {
    for (final art in [
      voteBackArt,
      voteApproveArt,
      voteRejectArt,
      missionBackArt,
      missionSuccessArt,
      missionFailArt,
    ]) {
      expect(File(art).existsSync(), isTrue, reason: '$art is not in the bundle');
    }
  });

  test('a label that is not a character has no art', () {
    expect(cardArtFor('Merlin the Wise'), isNull);
    expect(cardArtFor(''), isNull);
  });
}
