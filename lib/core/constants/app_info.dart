/// Static app metadata shown on the About section and the home footer.
abstract final class AppInfo {
  static const name = 'Avalon Companion';
  static const version = '1.13.0';
  static const repository = 'Akiprofit/avalon-companion';
  static const releasesUrl =
      'https://github.com/Akiprofit/avalon-companion/releases/latest';
  static const disclaimer =
      'Unofficial fan-made companion for The Resistance: Avalon. '
      'Not affiliated with or endorsed by the game\'s publisher.';
  static const privacy =
      'Avalon Companion works offline: narrating a match and playing solo never '
      'need a network. Table mode talks to the other devices at your table over '
      'your own Wi-Fi and nothing else, and it carries names, seats and '
      'connection state only. When the phone is on Wi-Fi, the app asks GitHub '
      'whether a newer release exists; that request sends nothing about you or '
      'your matches, and the APK downloads only when you tap it. Mobile data is '
      'never used. The app stores no player-to-character information, because '
      'it never receives any: the physical cards hold the secret roles. Match '
      'history never contains role data.';
  static const credits =
      'Design and build: Akiprofit. '
      'Typography: Cinzel (Natanael Gama) and Inter (Rasmus Andersson), '
      'both under the SIL Open Font License.';
}
