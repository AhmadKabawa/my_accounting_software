import 'package:intl/intl.dart';

/// Date formatting helpers for the application's fixed Syria time zone.
///
/// Syria is represented as UTC+03:00 without daylight-saving transitions.
abstract final class AppDateFormatter {
  static const Duration syriaOffset = Duration(hours: 3);

  static DateTime toSyria(DateTime value) =>
      value.toUtc().add(syriaOffset);

  static String format(
    DateTime value, {
    required String locale,
    String? pattern,
  }) {
    final date = toSyria(value);
    return pattern == null
        ? DateFormat.yMMMd(locale).add_jm().format(date)
        : DateFormat(pattern, locale).format(date);
  }

  static String formatDate(
    DateTime value, {
    required String locale,
  }) => DateFormat.yMMMd(locale).format(toSyria(value));
}
