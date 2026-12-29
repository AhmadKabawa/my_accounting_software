import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/foundation/date/syria_time.dart';

/// Date formatting helpers for the application's fixed Syria time zone.
///
/// Syria is represented as UTC+03:00 without daylight-saving transitions.
/// The returned DateTime carries Syria wall-clock fields in a UTC container,
/// so formatting is independent of the device's local time zone.
abstract final class AppDateFormatter {
  static const Duration syriaOffset = SyriaTime.offset;

  static DateTime toSyria(DateTime value) => SyriaTime.toWallClock(value);

  static String format(
    DateTime value, {
    required MaterialLocalizations localizations,
  }) {
    final date = toSyria(value);
    return '${localizations.formatMediumDate(date)} '
        '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
  }

  static String formatDate(
    DateTime value, {
    required MaterialLocalizations localizations,
  }) => localizations.formatMediumDate(toSyria(value));
}
