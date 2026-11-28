import 'package:avalon_companion/game_engine/engine/game_engine.dart';
import 'package:avalon_companion/game_engine/models/composition.dart';
import 'package:avalon_companion/game_engine/models/game_state.dart';
import 'package:avalon_companion/game_engine/models/phase.dart';
import 'package:avalon_companion/game_engine/models/player.dart';
import 'package:avalon_companion/game_engine/rules/avalon_tables.dart';
import 'package:flutter_test/flutter_test.dart';

/// ---- helpers -------------------------------------------------------------

List<Player> _seats(int count) => [
      for (var i = 1; i <= count; i++) Player(seat: i, name: 'P$i'),
    ];

GameState _newGame({int players = 5, bool lady = true}) => GameEngine.create(
      players: _seats(players),
      composition: Composition.official(players),
      ladyOfTheLake: lady,
      startedAt: DateTime(2026, 1, 1),
    );

/// Night, then the first King's draw. The King is always seat 1.
GameState _firstDay(GameState state) => GameEngine.chooseLord(
      GameEngine.endNight(GameEngine.startNight(state)),
      seat: 1,
    );

/// One approved quest from the day, resolved with [failCards] failures.
GameState _quest(GameState state, {int failCards = 0}) {
  final ready = GameEngine.beginTeamSelection(state);
  final team = ready.players
      .take(ready.requiredTeamSize)
      .map((player) => player.seat)
      .toList();
  final proposed = GameEngine.proposeTeam(ready, team);
  final recorded = GameEngine.recordVotes(
    proposed,
    approve: ready.playerCount,
    reject: 0,
  );
  final resolved = GameEngine.resolveTeamVote(recorded);
  return GameEngine.recordQuest(resolved, failCards: failCards);
}

/// Uses the Lady's turn, if it is open, on the first seat she may examine.
GameState _takeLadyTurn(GameState state) {
  if (state.phase != Phase.lady) return state;
  return GameEngine.resolveLady(
    state,
    seat: GameEngine.ladyCandidates(state).first,
  );
}

/// Plays one quest per entry in [fails], taking the Lady's turn when it opens.
///
/// Returns the state right after each quest resolved, before the next turn is
/// taken, so a test can pin exactly when the token comes out.
List<GameState> _playQuests(GameState state, List<int> fails) {
  final states = <GameState>[];
  var current = state;
  for (final fail in fails) {
    current = _takeLadyTurn(current);
    current = _quest(current, failCards: fail);
    states.add(current);
  }
  return states;
}

void main() {
  group('the token', () {
    test('is absent unless the rule is switched on', () {
      final plain = _firstDay(_newGame(lady: false));

      expect(plain.ladyOfTheLake, isFalse);
      expect(plain.ladySeat, isNull);
      expect(plain.ladyUses, 0);
      expect(plain.ladySeen, isEmpty);
    });

    test('starts with the player on the first King\'s right', () {
      final day = _firstDay(_newGame());

      expect(day.ladyOfTheLake, isTrue);
      expect(day.leaderSeat, 1);
      expect(day.ladySeat, 5, reason: 'seat 5 plays before seat 1');
    });

    test('wraps around the table when the King is the last seat', () {
      final day = GameEngine.chooseLord(
        GameEngine.endNight(GameEngine.startNight(_newGame())),
        seat: 5,
      );

      expect(day.ladySeat, 4);
    });

    test('is not handed out again by a later King draw', () {
      final day = _firstDay(_newGame());
      final later = GameEngine.chooseLord(
        day.copyWith(phase: Phase.lordSelection),
        seat: 3,
      );

      expect(later.ladySeat, 5);
    });

    test('is public state, so the seen list is immutable', () {
      final day = _firstDay(_newGame());

      expect(() => day.ladySeen.add(1), throwsA(isA<UnsupportedError>()));
    });
  });

  group('the turn', () {
    test('opens after quests II, III and IV', () {
      final states = _playQuests(_firstDay(_newGame()), [0, 0, 1, 1, 1]);

      expect(states[0].phase, Phase.dayDiscussion);
      expect(states[1].phase, Phase.lady);
      expect(states[1].questNumber, 3);
      expect(states[1].ladyNext, Phase.dayDiscussion);
      expect(states[2].phase, Phase.lady);
      expect(states[2].questNumber, 4);
      expect(states[3].phase, Phase.lady);
      expect(states[3].questNumber, 5);
    });

    test('does not open after the first quest', () {
      final first = _playQuests(_firstDay(_newGame()), [0]).single;

      expect(first.phase, Phase.dayDiscussion);
      expect(first.ladyUses, 0);
    });

    test('does not open after the fifth quest', () {
      final states = _playQuests(_firstDay(_newGame()), [0, 0, 1, 1, 1]);

      expect(states[4].phase, Phase.evilVictory);
      expect(states[4].ladyUses, 3);
    });

    test('never opens on a quest that ends the match', () {
      // Three successes decide the match for Good, even though the Lady would
      // otherwise be due after quest III.
      final states = _playQuests(_firstDay(_newGame()), [0, 0, 0]);

      expect(states[2].phase, Phase.assassination);
      expect(states[2].ladyUses, 1, reason: 'only the second quest was taken');
    });

    test('returns to the wheel when a new King is drawn after the quest', () {
      final day = _playQuests(_firstDay(_newGame()), [0]).single;
      final ready = GameEngine.beginTeamSelection(day);
      final team = ready.players
          .take(ready.requiredTeamSize)
          .map((player) => player.seat)
          .toList();
      final proposed = GameEngine.proposeTeam(ready, team);
      final recorded = GameEngine.recordVotes(
        proposed,
        approve: ready.playerCount,
        reject: 0,
      );
      final resolved = GameEngine.resolveTeamVote(recorded);
      final lady = GameEngine.recordQuest(
        resolved,
        failCards: 0,
        drawLord: true,
      );

      expect(lady.phase, Phase.lady);
      expect(lady.ladyNext, Phase.lordSelection);

      final next = GameEngine.resolveLady(lady, seat: 2);
      expect(next.phase, Phase.lordSelection);
    });

    test('offers every other seat, never the holder', () {
      final lady = _playQuests(_firstDay(_newGame()), [0, 0]).last;

      expect(lady.phase, Phase.lady);
      expect(GameEngine.ladyCandidates(lady), [1, 2, 3, 4]);
    });

    test('refuses the holder, a used seat, and an absent seat', () {
      final lady = _playQuests(_firstDay(_newGame()), [0, 0]).last;

      expect(
        () => GameEngine.resolveLady(lady, seat: 5),
        throwsA(isA<GameRuleException>()),
        reason: 'the holder cannot examine themselves',
      );
      expect(
        () => GameEngine.resolveLady(lady, seat: 9),
        throwsA(isA<GameRuleException>()),
      );

      final used = GameEngine.resolveLady(lady, seat: 2);
      final again = _quest(used, failCards: 1);
      expect(again.phase, Phase.lady);
      expect(GameEngine.ladyCandidates(again), [1, 3, 4]);
      expect(
        () => GameEngine.resolveLady(again, seat: 5),
        throwsA(isA<GameRuleException>()),
        reason: 'seat 5 already used the Lady',
      );
    });

    test('passes the token to the examined seat and spends one use', () {
      final lady = _playQuests(_firstDay(_newGame()), [0, 0]).last;
      final after = GameEngine.resolveLady(lady, seat: 3);

      expect(after.phase, Phase.dayDiscussion);
      expect(after.ladySeat, 3);
      expect(after.ladyUses, 1);
      expect(after.ladySeen, [5]);
      expect(after.ladyNext, isNull);
    });

    test('cannot be used after the third use', () {
      var game = _firstDay(_newGame());
      for (var quest = 0; quest < 5; quest++) {
        game = _takeLadyTurn(game);
        game = _quest(game, failCards: quest >= 2 ? 1 : 0);
      }

      expect(game.phase, Phase.evilVictory);
      expect(game.ladyUses, 3);
      expect(game.ladySeat, isNotNull);
    });

    test('skip leaves the token and the use where they are', () {
      final lady = _playQuests(_firstDay(_newGame()), [0, 0]).last;
      final skipped = GameEngine.skipLady(lady);

      expect(skipped.phase, Phase.dayDiscussion);
      expect(skipped.ladySeat, 5);
      expect(skipped.ladyUses, 0);
      expect(skipped.ladySeen, isEmpty);
      expect(skipped.ladyNext, isNull);
    });

    test('skip is refused outside the turn', () {
      final day = _firstDay(_newGame());

      expect(() => GameEngine.skipLady(day), throwsA(isA<GameRuleException>()));
    });

    test('the rule tables pin the three uses', () {
      expect(AvalonTables.ladyUses, 3);
      expect(AvalonTables.ladyAfterQuests, {2, 3, 4});
    });
  });
}
