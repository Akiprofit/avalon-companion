/// Spacing, radius and motion tokens — master plan §3.4 and `flutter-ui-design`.
abstract final class Space {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;

  /// Horizontal screen padding.
  static const screenPadding = 24.0;
}

abstract final class Radii {
  static const chip = 6.0;
  static const input = 10.0;
  static const card = 12.0;
  static const sheet = 20.0;
}

abstract final class Motion {
  static const micro = Duration(milliseconds: 130);
  static const transition = Duration(milliseconds: 280);
  static const dramatic = Duration(milliseconds: 520);

  /// How long a private card must be held before it turns over.
  static const holdToReveal = Duration(seconds: 3);

  /// How long a revealed card stays face up before it hides itself again.
  static const revealDwell = Duration(seconds: 3);

  /// One half of the card's 3D turn: face-down to face-up, and back.
  static const cardFlip = Duration(milliseconds: 500);

  /// One full breath of the face-down card's idle float.
  static const cardFloat = Duration(milliseconds: 6000);
}

/// The quest board's own sizes.
///
/// Five emblems and the path between them share one phone-width row, so the
/// emblem is sized to fit the narrowest screen the app supports and grows only
/// when the board has room to spare.
abstract final class QuestMetrics {
  /// The diameter of one emblem on a normal phone.
  static const emblem = 56.0;

  /// The diameter below [narrowWidth], where five emblems must still fit.
  static const emblemNarrow = 46.0;

  /// The width below which the tracker uses [emblemNarrow].
  static const narrowWidth = 380.0;

  /// The gold rule that joins one emblem to the next.
  static const pathThickness = 2.0;

  /// Height of the final-result banner.
  static const banner = 52.0;
}

/// The private character card a phone holds up to its own eyes.
///
/// The art is the print pack's own 2.5 x 3.5 card, so the widget keeps that
/// ratio and never stretches a face to fill a screen.
abstract final class CardMetrics {
  /// The card's width on a phone.
  static const width = 220.0;

  /// The print ratio of the pack: 2.5 inches wide, 3.5 tall.
  static const aspectRatio = 2.5 / 3.5;

  /// The card's corners. The art carries its own gold edge; the clip keeps the
  /// image inside the same radius as the card it sits on.
  static const radius = Radii.card;

  /// The hold ring sits this far outside the card's edge, so it never covers
  /// the art while the player is pressing.
  static const holdRingInset = 7.0;

  /// The stroke of that ring.
  static const holdRingWidth = 3.0;

  /// The width of the text under the card. Wider than the card itself, so a
  /// rule line wraps to a readable measure instead of a narrow ribbon.
  static const revealWidth = 280.0;

  /// How far the face-down card drifts at the top of its idle float.
  static const floatRise = 3.0;
}

/// The board's own sizes when a match is running.
///
/// The lobby keeps the smaller QR layout. Once the cards are out the board takes
/// the glass: five quests are read from across a table, the vote track is a row
/// of tokens, and the narrator dock sits along the bottom.
abstract final class TableMetrics {
  /// A quest emblem on the board, and the larger one on a wide board.
  static const emblem = 72.0;
  static const emblemLarge = 88.0;

  /// A quest space on the board itself. The board is a tabletop, not a strip:
  /// the wide board gets the largest tiles, a board held sideways the compact
  /// ones, and a phone stacks them down the glass.
  static const questSpaceLarge = 124.0;
  static const questSpace = 104.0;
  static const questSpaceSmall = 84.0;

  /// The gold path that joins one quest space to the next.
  static const questPath = 3.0;

  /// The board slab: frame thickness, corner radius and inner padding.
  static const boardFrame = 2.0;
  static const boardRadius = 20.0;
  static const boardPadding = 20.0;

  /// The width at which the quest board and its compact side rail share the
  /// glass instead of stacking.
  static const railBreakpoint = 860.0;

  /// The diameter of one rejection position, and of the moving marker.
  static const voteSlot = 28.0;
  static const voteMarker = 34.0;

  /// A forged rejection seal on the board's foot, and the compact one.
  static const rejectionSeal = 40.0;
  static const rejectionSealSmall = 32.0;

  /// Height of the narrator dock when it is collapsed.
  static const narratorCollapsed = 64.0;

  /// The most of the screen the expanded narrator may take, so the board is
  /// never covered by its own controls.
  static const narratorMaxHeight = 300.0;

  /// A compact seat row on the match board.
  static const seatRow = 34.0;
}

/// Minimum touch target required by `avalon-ui-system`.
const double kMinTapTarget = 48;

/// The reading measure on a wide screen.
///
/// The layout is the phone layout, unchanged: a tablet simply centres it in a
/// column this wide instead of stretching every card and every line of text
/// across the glass. 600 dp leaves 560 dp of text after the screen padding —
/// roughly 70 characters, which is still comfortable to read aloud from.
const double kMaxContentWidth = 600;

/// The board's measure.
///
/// A board is read from across a table, not held, so it gets a wider column than
/// the solo screens: the QR and the code sit on one side, the seats on the other.
const double kBoardContentWidth = 900;

/// The board's measure while a match is running.
///
/// The lobby is two columns of code and seats. Once the cards are out, the
/// board is the whole task, so it gets a wider measure before the glass is left
/// empty.
const double kTableMatchContentWidth = 1120;

/// At or above this width the board lays out in two columns.
const double kBoardBreakpoint = 720;

/// The board's QR, and the larger one drawn on a wide board.
const double kJoinQrSize = 220;
const double kJoinQrSizeLarge = 320;
