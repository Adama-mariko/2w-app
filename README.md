# 2W App

Application Android en Flutter : le client scanne un QR et paie avec son PIN, le marchand affiche son QR, voit son solde et reçoit « Cash reçu ». V1 avec paiements simulés.

Part of 2W, paiement par QR code. Start with [2w](../2w), which presents the project.
La logique est dans `2w-api` et le tableau de bord dans `2w-admin`.

## Lancer

Flutter 3.44 ou plus.

```bash
flutter pub get
flutter run
flutter test
```

Les écrans suivent la maquette [2W_Maquette_V1.pdf](../2w/docs/maquettes/2W_Maquette_V1.pdf).
