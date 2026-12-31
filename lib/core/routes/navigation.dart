import 'dart:async';

import 'package:get/get.dart';

/// Raccourcis de navigation : on n'attend jamais la fin d'un écran, d'où le `unawaited`.

/// Va sur un écran et efface tout l'historique (après connexion, déconnexion…).
void offAll(String route, {Object? arguments}) =>
    unawaited(Get.offAllNamed<void>(route, arguments: arguments));

/// Ouvre un écran par-dessus l'actuel.
void push(String route, {Object? arguments}) =>
    unawaited(Get.toNamed<void>(route, arguments: arguments));

/// Remplace l'écran actuel.
void replace(String route, {Object? arguments}) =>
    unawaited(Get.offNamed<void>(route, arguments: arguments));
