part of 'app_button.dart';

/// Content-sized, directionally end-aligned actions with a token gutter.
/// Wrap rather than stretch or overflow when the labels cannot share a line.
class AppButtonGroup extends StatelessWidget {
  const AppButtonGroup({super.key, required this.buttons});

  final List<AppButton> buttons;

  @override
  Widget build(BuildContext context) {
    if (buttons.isEmpty) return const SizedBox.shrink();
    final gap = context.ui.spacing.sm;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      heightFactor: 1,
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: gap,
        runSpacing: gap,
        children: [for (final button in buttons) button._contentSized()],
      ),
    );
  }
}
