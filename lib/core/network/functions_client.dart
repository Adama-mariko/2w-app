import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:dartz/dartz.dart';

import '../logger/app_logger.dart';
import 'network_error.dart';

/// Appelle les fonctions de `2w-api` et transforme toute panne en [NetworkError].
class FunctionsClient {
  FunctionsClient(
    this._functions, {
    this.timeout = const Duration(seconds: 30),
  });

  final FirebaseFunctions _functions;
  final Duration timeout;

  Future<Either<NetworkError, Map<String, dynamic>>> call(
    String name, [
    Map<String, dynamic>? data,
  ]) async {
    try {
      final result = await _functions
          .httpsCallable(name)
          .call<Object?>(data)
          .timeout(timeout);
      final payload = result.data;
      return Right(
        payload is Map
            ? Map<String, dynamic>.from(payload)
            : <String, dynamic>{},
      );
    } on FirebaseFunctionsException catch (error) {
      AppLogger.w(
        'Appel $name refusé : ${error.code} · ${error.message} · ${error.details}',
      );
      return Left(NetworkError.fromFunctionsException(error));
    } on TimeoutException {
      AppLogger.w('Appel $name sans réponse');
      return Left(NetworkError.timeout());
    } catch (error, stackTrace) {
      AppLogger.e('Appel $name en échec', error, stackTrace);
      return Left(NetworkError.unknown());
    }
  }
}
