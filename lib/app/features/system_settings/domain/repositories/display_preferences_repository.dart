import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import '../entity/display_preferences.dart';

abstract interface class DisplayPreferencesRepository {
  Future<Either<Failure, DisplayPreferences>> load(int? branch);
  Future<Either<Failure, DisplayPreferences>> save(DisplayPreferences prefs, int? branch);
  Future<Either<Failure, Map<String, String>>> loadPolicy();
  Future<Either<Failure, Map<String, String>>> savePolicy(String operation, String side);
}
