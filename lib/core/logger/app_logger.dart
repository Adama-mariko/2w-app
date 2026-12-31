import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

/// Journal de l'app. Rien n'est écrit en production, et jamais de PIN, de solde ni de jeton.
class AppLogger {
  AppLogger._();

  static final Logger _logger = Logger(
    level: kReleaseMode ? Level.off : Level.debug,
    printer: PrettyPrinter(methodCount: 0, noBoxingByDefault: true),
  );

  static void d(String message) => _logger.d(message);
  static void i(String message) => _logger.i(message);
  static void w(String message) => _logger.w(message);
  static void e(String message, [Object? error, StackTrace? stackTrace]) =>
      _logger.e(message, error: error, stackTrace: stackTrace);
}
