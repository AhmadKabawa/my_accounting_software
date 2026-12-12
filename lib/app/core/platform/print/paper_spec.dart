/// Physical paper dimensions in millimetres.
final class PaperSpec {
  const PaperSpec.custom({
    required this.widthMm,
    required this.heightMm,
    this.marginMm = 0,
    this.orientation = PaperOrientation.portrait,
  }) : assert(widthMm > 0),
       assert(heightMm > 0),
       assert(marginMm >= 0);

  const PaperSpec.a4({this.orientation = PaperOrientation.portrait})
    : widthMm = 210,
      heightMm = 297,
      marginMm = 0;

  final double widthMm;
  final double heightMm;
  final double marginMm;
  final PaperOrientation orientation;
}

enum PaperOrientation { portrait, landscape }
