part of 'app_entity_picker.dart';

enum _AppEntityLayout { phone, tablet, desktop }

_AppEntityLayout _layoutOf(BuildContext context) {
  return switch (context.ui.screen.type) {
    ScreenType.mobile => _AppEntityLayout.phone,
    ScreenType.tablet => _AppEntityLayout.tablet,
    ScreenType.desktop => _AppEntityLayout.desktop,
  };
}
