/// Backend capabilities that gate color-list operations.
///
/// Hue-family filtering and sorting remain disabled until the server exposes
/// the generated hue/family/luminance query contract. Colors are server-paginated;
/// enabling client-side page sorting would produce incomplete results.
abstract final class ColorsCapabilities {
  static const bool serverHue = false;
}
