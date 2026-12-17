/// Route paths. Screens navigate by these constants, never by literals.
///
/// Lives in `core/` so features can navigate without importing `app/`
/// (which imports every feature).
abstract final class AppRoutes {
  static const map = '/';

  /// Temporary board playground (D-014, `kShowPlayground`).
  static const playground = '/playground';
  static const playgroundFull = '/playground/full';
  static const playgroundBeaver = '/playground/beaver';
  static const playgroundPony = '/playground/pony';
}
