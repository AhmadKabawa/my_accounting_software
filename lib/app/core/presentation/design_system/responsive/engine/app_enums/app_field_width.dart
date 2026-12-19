part of '../app_enums.dart';

/// Preferred logical-pixel widths for forms (not scaled by screen size).
/// Choose a wider role when translated labels, suffix controls or errors
/// need extra room. A full field occupies the available row.
enum AppFieldWidth {
  extraSmall(AppComponentSize.fieldExtraSmallWidth),
  small(AppComponentSize.fieldSmallWidth),
  medium(AppComponentSize.fieldMediumWidth),
  full(AppComponentSize.full);

  const AppFieldWidth(this.token);

  final AppComponentSize token;

  double of(BuildContext context) => token.of(context);
}
