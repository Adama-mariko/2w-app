# 2W App

Application Android 2W, le paiement par QR code de World-Wallet (V1, paiements simulés).

Le projet compte trois dépôts :

| Dépôt | Rôle |
| --- | --- |
| **2w-api** | Cloud Functions Firebase (TypeScript), règles Firestore et Storage |
| **2w-app** | Application Android Flutter, côté client et marchand |
| **2w-admin** | Tableau de bord web SvelteKit pour World-Wallet |

Application Android en Flutter : le client scanne un QR et paie avec son PIN, le marchand affiche son QR, voit son solde et reçoit « Cash reçu ». V1 avec paiements simulés.


## Lancer

Flutter 3.44 ou plus, et un téléphone Android (ou un émulateur).

```bash
flutter pub get
flutter analyze && flutter test
```

### En local, sans projet Firebase

1. Dans `2w-api`, lancez les émulateurs : `firebase emulators:start`.
2. Lancez l'app sur le point d'entrée `main_local.dart`.

```bash
# Émulateur Android : le PC se joint par 10.0.2.2 (valeur par défaut)
flutter run -t lib/main_local.dart

# Vrai téléphone en USB : redirigez les ports, puis utilisez l'hôte 0.0.0.0
# (127.0.0.1 est remplacé en silence par 10.0.2.2 sur Android, qui n'existe pas sur un vrai téléphone)
adb reverse tcp:8080 tcp:8080 && adb reverse tcp:9099 tcp:9099 && adb reverse tcp:5001 tcp:5001 && adb reverse tcp:9199 tcp:9199
flutter run -t lib/main_local.dart --dart-define=EMULATOR_HOST=0.0.0.0

# Vrai téléphone en Wi-Fi : l'adresse IP du PC sur le même réseau
flutter run -t lib/main_local.dart --dart-define=EMULATOR_HOST=192.168.1.20
```

L'app se branche alors sur le projet fictif `demo-2w` : rien ne part vers Google.

### Projets Firebase réels

`main_dev.dart` (projet de test) et `main_prod.dart` (projet livré) lisent `android/app/google-services.json`, que vous téléchargez dans la console Firebase. Ce fichier n'est jamais committé.

## Architecture

Même logique que l'app Jeko, en plus léger :

```
lib/
  bootstrap.dart, main_local.dart, main_dev.dart, main_prod.dart
  core/
    environnement/   local (émulateurs), dev, prod
    network/         FunctionsClient, NetworkError {id, message, extras}, injection get_it
    hive/            LocalCache : cache chiffré, lu hors connexion
    storage/         clé de chiffrement dans le coffre sécurisé d'Android
    routes/  theme/  logger/  common/view_models/
  features/<fonctionnalité>/
    models/  repositories/  view_model/  view/  widgets/
```

- **MVVM** : `Provider` + `ChangeNotifier`, un `ViewModel` par écran qui prévient la vue par `onEvent`.
- **Dépôts** : une interface abstraite et son implémentation, qui renvoient `Either<NetworkError, T>` (`dartz`).
- **Hors connexion** : les données lues sont copiées dans `LocalCache` (Hive chiffré) avec leur date. Sans réseau, l'app les affiche en lecture seule avec « Dernière mise à jour ». Le PIN n'est jamais stocké, et payer exige le réseau : le serveur reste seul juge du solde et des plafonds. Le cache est vidé à la déconnexion.

Les écrans suivent la maquette `2W_Maquette_V1.pdf`.
