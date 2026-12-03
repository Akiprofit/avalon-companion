import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/host_services.dart';
import '../../../game_engine/controllers/game_session_controller.dart';
import '../../../game_engine/models/composition.dart';
import '../../../game_engine/models/game_state.dart';
import '../../../game_engine/models/phase.dart';
import '../model/room_code.dart';
import '../model/room_state.dart';
import '../protocol/table_announcement.dart';
import '../protocol/table_connection.dart';
import '../table_mode_providers.dart';
import 'table_announcer.dart';
import 'table_announcer_control.dart';
import 'table_game_bridge.dart';
import 'table_host_server.dart';
import 'table_host_transport.dart';
import 'table_room.dart';

/// What the board is doing.
sealed class TableHostState {
  const TableHostState();
}

/// Nothing has been started yet. The screen starts the room on first build.
final class TableHostIdle extends TableHostState {
  const TableHostIdle();
}

final class TableHostStarting extends TableHostState {
  const TableHostStarting();
}

/// The room is open. [room] is the public projection: code, address, seats.
/// It has no token and no private bookkeeping, so the screen cannot render one.
final class TableHostRunning extends TableHostState {
  const TableHostRunning(this.room);

  final RoomState room;
}

final class TableHostFailed extends TableHostState {
  const TableHostFailed(this.failure);

  final HostBindFailure failure;
}

final class TableHostClosed extends TableHostState {
  const TableHostClosed();
}

/// How the board's sockets are made. Overridden in widget tests.
typedef TableHostTransportFactory = TableHostTransport Function();

/// How the LAN announcement is made. Overridden in widget tests.
typedef TableAnnouncerFactory = TableAnnouncerControl Function(
  TableAnnouncement announcement,
  int port,
);

final tableHostTransportFactoryProvider = Provider<TableHostTransportFactory>(
  (ref) => IoTableHostServer.new,
);

final tableAnnouncerFactoryProvider = Provider<TableAnnouncerFactory>(
  (ref) => (announcement, port) =>
      TableAnnouncer(announcement: announcement, port: port),
);

final tableHostControllerProvider =
    NotifierProvider<TableHostController, TableHostState>(
  TableHostController.new,
);

/// Opens the room, keeps it alive, and tears it down.
///
/// It owns the timers the pure room deliberately does not: a five-second sweep
/// for silent phones, and nothing else. Everything it talks to is behind an
/// interface, so a widget test drives the whole lobby with in-memory
/// connections and never binds a port.
class TableHostController extends Notifier<TableHostState> {
  TableHostTransport? _transport;
  TableAnnouncerControl? _announcer;
  TableRoom? _room;
  TableGameBridge? _bridge;
  HostServices? _hostServices;
  StreamSubscription<TableConnection>? _connectionSub;
  StreamSubscription<RoomState>? _stateSub;
  Timer? _sweepTimer;
  Timer? _addressTimer;

  /// How often the board re-reads its own Wi-Fi address. Slow on purpose: a
  /// DHCP change is rare, and the screen does not need to flicker for it.
  static const Duration addressCheckInterval = Duration(seconds: 10);

  @override
  TableHostState build() {
    ref.onDispose(() {
      // The container is going away; timers must not outlive it.
      unawaited(_teardown());
    });
    // The bridge is created when a room opens; until then the callback is a
    // no-op. Listening here, in build, is what keeps the room's public snapshot
    // in step with the match the tablet is running.
    ref.listen<GameState?>(
      gameSessionProvider,
      (_, next) => _bridge?.onGame(next),
      fireImmediately: true,
    );
    return const TableHostIdle();
  }

  /// Opens the room. A second call while starting or running does nothing.
  Future<void> start() async {
    final current = state;
    if (current is TableHostStarting || current is TableHostRunning) return;

    state = const TableHostStarting();

    final transport = ref.read(tableHostTransportFactoryProvider)();
    _transport = transport;

    final (binding, failure) = await transport.bind();
    if (binding == null) {
      await transport.close();
      _transport = null;
      state = TableHostFailed(failure ?? HostBindFailure.refused);
      return;
    }

    final code = RoomCode.generate();
    final boardName = ref.read(tableBoardNameProvider);
    final room = TableRoom(
      code: code,
      address: binding.address,
      port: binding.port,
      boardName: boardName,
    );
    _room = room;

    // The board runs its own match. A paused local match from Home cannot be
    // dealt to phones — it is already past preparation — so adopting it would
    // leave the board showing "Not dealt" with no way forward. Keep a match
    // that has not left preparation; otherwise clear the stale session and
    // let the table start clean.
    final existing = ref.read(gameSessionProvider);
    if (existing != null && existing.phase != Phase.preparation) {
      ref.read(gameSessionProvider.notifier).abort();
    }

    final bridge = TableGameBridge(ref, room);
    _bridge = bridge;
    bridge.attach();
    bridge.onGame(ref.read(gameSessionProvider));

    _connectionSub = transport.connections.listen(room.attach);
    _stateSub = room.states.listen((roomState) {
      if (state is TableHostRunning) state = TableHostRunning(roomState);
    });
    _sweepTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => room.sweep(),
    );
    _addressTimer = Timer.periodic(
      addressCheckInterval,
      (_) => unawaited(refreshAddress()),
    );

    final announcer = ref.read(tableAnnouncerFactoryProvider)(
      TableAnnouncement(code: code, port: binding.port, boardName: boardName),
      binding.port,
    );
    _announcer = announcer;
    unawaited(announcer.start());

    // The board is watched from across the table; letting the screen sleep
    // would end the room.
    final hostServices = ref.read(hostServicesProvider);
    _hostServices = hostServices;
    unawaited(hostServices.setKeepAwake(true));

    state = TableHostRunning(room.state);
  }

  /// Re-reads the board's Wi-Fi address and publishes it if it moved.
  ///
  /// Called on a timer while the room is open, and directly by the tests. The
  /// socket is bound to `0.0.0.0`, so the room keeps serving either way; what
  /// goes stale without this is the address in the QR and on the screen, which
  /// is exactly what the next phone types.
  Future<void> refreshAddress() async {
    final room = _room;
    if (room == null) return;
    final read = ref.read(tableAddressReaderProvider);
    room.updateAddress(await read());
  }

  /// Deals the selected composition across the seated players.
  ///
  /// False when there is no room, no match, or the deal is already out.
  bool distributeCharacters() => _bridge?.distribute() ?? false;

  /// Starts a match for the phones at the table, with the chosen composition or
  /// the official default for its size, and the optional rules the MC picked.
  bool startMatch({Composition? composition, bool ladyOfTheLake = false}) =>
      _bridge?.startMatch(
        composition: composition,
        ladyOfTheLake: ladyOfTheLake,
      ) ??
      false;

  /// Advances the table through a step only the board can take.
  bool advance() => _bridge?.advance() ?? false;

  /// Passes the Lady's turn when the holder's phone is away.
  bool skipLady() => _bridge?.skipLady() ?? false;

  /// Releases a seat from the board, e.g. a phone that is not coming back.
  void releaseSeat(int seat) {
    final room = _room;
    if (room == null) return;
    if (room.releaseSeat(seat)) state = TableHostRunning(room.state);
  }

  /// Closes the room for everyone and leaves the screen in a closed state.
  Future<void> closeRoom() async {
    await _teardown();
    state = const TableHostClosed();
  }

  Future<void> _teardown() async {
    _sweepTimer?.cancel();
    _sweepTimer = null;

    _addressTimer?.cancel();
    _addressTimer = null;

    final bridge = _bridge;
    _bridge = null;
    await bridge?.dispose();

    // Cancelling takes effect immediately; the returned future only reports
    // when the stream has finished tidying up. Nothing below depends on that
    // report, and waiting for it would stall the screen if a socket's stream
    // never completes, so the cancels are fire-and-forget.
    final connectionSub = _connectionSub;
    _connectionSub = null;
    if (connectionSub != null) unawaited(connectionSub.cancel());

    final stateSub = _stateSub;
    _stateSub = null;
    if (stateSub != null) unawaited(stateSub.cancel());

    final announcer = _announcer;
    _announcer = null;
    await announcer?.stop();

    final room = _room;
    _room = null;
    await room?.close();

    final transport = _transport;
    _transport = null;
    await transport?.close();

    final hostServices = _hostServices;
    _hostServices = null;
    await hostServices?.setKeepAwake(false);
  }
}
