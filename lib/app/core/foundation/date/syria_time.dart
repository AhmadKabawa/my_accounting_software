/// Fixed Syria UTC+03:00 conversion, without daylight-saving transitions.
///
/// The returned DateTime carries Syria wall-clock fields in a UTC container.
/// It is not the UTC instant corresponding to those fields.
abstract final class SyriaTime {
  static const Duration offset = Duration(hours: 3);

  static DateTime toWallClock(DateTime value) => value.toUtc().add(offset);
}
