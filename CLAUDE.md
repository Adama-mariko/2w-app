# 2w-app

Lis `../2w/PLAN.md` avant de coder. Les écrans suivent `../2w/docs/maquettes/2W_Maquette_V1.pdf` (38 écrans validés) : orange #FF6B00, noir, blanc, textes en français.

L'app ne calcule ni solde ni plafond : elle appelle les fonctions de `2w-api`. Bouton de paiement bloqué au premier clic. Aucune clé ni keystore dans le dépôt.

Commandes : `flutter analyze`, `flutter test`, `dart format lib test`. Architecture comme Jeko : `core/` + `features/<f>/{models,repositories,view_model,view,widgets}`, Provider, get_it, `Either<NetworkError, T>`. Tout ce qui s'affiche vient du cache local (`LocalCache`, Hive chiffré) quand il n'y a pas de réseau. Jamais de PIN stocké.
