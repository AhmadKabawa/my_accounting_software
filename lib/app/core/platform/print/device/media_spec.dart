import 'package:equatable/equatable.dart';

/// Physical media geometry and feed behavior.
enum MediaKind { continuous, gap, blackMark, sheet }

/// Immutable paper or roll media definition, measured in millimetres.
final class MediaSpec extends Equatable {
  const MediaSpec({
    required this.kind,
    required this.widthMm,
    required this.heightMm,
    this.gapMm,
    this.columns = 1,
  });

  final MediaKind kind;
  final double widthMm;
  final double heightMm;
  final double? gapMm;
  final int columns;

  @override
  List<Object?> get props => [kind, widthMm, heightMm, gapMm, columns];
}

/// Common label and sheet media presets.
abstract final class MediaPresets {
  static const label50x30 = MediaSpec(
    kind: MediaKind.gap,
    widthMm: 50,
    heightMm: 30,
  );
  static const label70x50 = MediaSpec(
    kind: MediaKind.gap,
    widthMm: 70,
    heightMm: 50,
  );
  static const rollCard50x30 = MediaSpec(
    kind: MediaKind.continuous,
    widthMm: 50,
    heightMm: 30,
  );
  static const rollCard70x50 = MediaSpec(
    kind: MediaKind.continuous,
    widthMm: 70,
    heightMm: 50,
  );
  static const a4Sheet = MediaSpec(
    kind: MediaKind.sheet,
    widthMm: 210,
    heightMm: 297,
    columns: 2,
  );
}
