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

Flutter 3.44 ou plus.

```bash
flutter pub get
flutter run
flutter test
```

Les écrans suivent la maquette `2W_Maquette_V1.pdf`.
