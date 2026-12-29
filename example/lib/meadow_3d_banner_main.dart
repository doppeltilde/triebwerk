import 'meadow_3d_banner.dart';

/// Alternate entrypoint that renders the 3D meadow banner candidates
/// offscreen and exits, instead of running the example app.
///
///   flutter run -d macos -t lib/meadow_3d_banner_main.dart
///
/// PNGs land in the app sandbox's temp directory (printed to the
/// console); a status window shows while rendering and closes itself
/// when done.
void main() {
  renderMeadow3DBanners();
}
