# MoneyMind — Gestion financière intelligente

**L’esprit libre, côté finances.** Une application Flutter de gestion financière personnelle, pensée pour un projet universitaire : registre local fiable, interface Material 3 violette, analyses explicables et simulateur interactif.

![Tableau de bord MoneyMind](docs/screenshots/dashboard-desktop.png)

Les quatre captures du dashboard, des analyses et du simulateur sont des rendus du véritable arbre Flutter, produits par les tests de widgets avec le mode démo. Une [capture de l’onboarding Android](docs/screenshots/onboarding-android.png) a aussi été prise sur l’émulateur après installation et lancement de l’APK le 24 novembre 2026. Ces vérifications ne constituent pas une validation iOS.

## Démarrer

Prérequis : **Flutter stable 3.47.8 ou ultérieur compatible, Dart 3.13.7+, JDK 17, Android SDK 36**, VS Code et ses extensions Dart/Flutter. Les versions exactes résolues sont conservées dans `pubspec.lock`.

Depuis un terminal déjà ouvert dans le dossier du projet (comme `C:\Users\LENOVO\Desktop\MoneyMind`) :

```powershell
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run
```

Pour récupérer le projet sur un autre poste, exécuter d’abord `git clone https://github.com/mlayehnawara-dotcom/MoneyMind.git`, puis `cd MoneyMind` depuis le dossier parent. Ne pas cloner à nouveau à l’intérieur d’un dossier MoneyMind déjà présent.

Démarrez un émulateur Android ou branchez un téléphone avec le débogage USB activé avant `flutter run`. Si Flutter propose plusieurs appareils, choisissez Android. Pour viser un appareil précis, utilisez son identifiant réel, par exemple `flutter run -d emulator-5554` si cet identifiant apparaît dans `flutter devices`. Ne saisissez pas de chevrons `<` ou `>` dans PowerShell. Au premier lancement, créez un profil vide ou activez explicitement les données de démonstration. Aucun compte cloud, clé API ni service payant n’est nécessaire. Une connexion est nécessaire pour installer les outils, dépendances et composants Android ; le cœur de l’application fonctionne ensuite hors ligne.

Les instructions complètes pour installer les outils, créer un émulateur et produire un APK sont dans [INSTALLATION.md](docs/INSTALLATION.md).

## Objectifs du projet

- Démontrer une architecture Flutter structurée, une navigation cohérente et une interface responsive.
- Garantir des calculs monétaires exacts et une persistance relationnelle locale.
- Expliquer les habitudes, prévisions, anomalies et recommandations à partir des opérations enregistrées.
- Permettre d’explorer l’impact d’un achat sans modifier son véritable registre.

## Fonctionnalités livrées

| Domaine | Comportement |
| --- | --- |
| Accueil | Solde, disponible, revenus, dépenses, épargne nette, budgets, score, courbe, opérations, objectifs et échéances |
| Transactions | Ajout, modification, suppression, recherche, type, catégorie, mois, tri, regroupement, commerçant, moyen de paiement, reçu et statut planifié |
| Budgets | Plafonds par catégorie et mois, seuil initial configurable, alertes 90 % et 100 %, progression réelle |
| Épargne | Création/modification/suppression d’objectifs, réservations, retraits, historique et effort mensuel suggéré |
| Analyses | Périodes 1/3/12 mois, courbe, donut, revenus/dépenses, épargne nette, comparaison des catégories et scores recalculés |
| Intelligence | Moyenne mobile pondérée, score pondéré, médiane/MAD, doublons possibles, journées et fréquence inhabituelles |
| Simulateur | Achat ou revenu hypothétique, réduction des dépenses restantes, risque, solde estimé et achat planifié après confirmation |
| Coach | Reconnaissance locale d’intentions françaises, réponses calculées sur le registre ; aucun LLM simulé |
| Récurrents | Rappels mensuels, échéance suivante, paiement confirmé explicitement, protection contre les doublons |
| Reçus | Photo/import, OCR latin local ML Kit sur Android/iOS, suggestions corrigibles, aperçu et saisie manuelle de secours |
| Alertes | Historique persistant, traitement/confirmation, déduplication, notifications locales et échéances programmées |
| Profil | Nom, revenu de référence, TND/EUR/USD, sombre/clair/système, catégories personnalisées, export/import JSON et réinitialisation |
| Protection | PIN facultatif de 6 chiffres, dérivation PBKDF2, coffre système, pause après 5 erreurs et biométrie facultative |

Le français est la langue livrée. L’anglais et l’arabe sont des extensions futures, sans sélecteur de langue fictif.

## Technologies et architecture

Flutter/Dart, Material 3, Riverpod 3, GoRouter, Drift/SQLite, `flutter_secure_storage`, `cryptography`, `fl_chart`, `flutter_local_notifications`, `image_picker`, ML Kit, `local_auth`, `intl`, `file_picker` et `path_provider`. La police Roboto et sa licence sont embarquées ; aucune police n’est téléchargée au lancement.

```text
lib/
  core/          # thème, navigation, composants, sécurité, notifications
  data/          # modèles, schéma SQLite et dépôt
  features/      # écrans organisés par fonctionnalité
  intelligence/  # prévisions, score, anomalies, recommandations, simulation
  app.dart       # démarrage, onboarding et verrouillage
  main.dart
test/            # calculs, dépôt SQLite, sécurité et widgets
integration_test/# parcours sur appareil avec une base de test isolée
docs/            # architecture, schéma, UML, démonstration et validation
```

Le dépôt exécute des requêtes SQL paramétrées via Drift. Les migrations sont écrites explicitement, sans génération de code requise. Riverpod recharge l’instantané après chaque mutation réussie ; les écrans liés se mettent à jour immédiatement. Les algorithmes sont indépendants des widgets et des canaux natifs. Voir [ARCHITECTURE.md](docs/ARCHITECTURE.md), [DATABASE.md](docs/DATABASE.md) et [UML.md](docs/UML.md).

## Règles financières

Tous les montants persistés sont des **entiers en millièmes de la devise du registre** : `12,345 DT → 12345`. EUR/USD autorisent deux décimales, stockées dans la même unité interne (`12,34 EUR → 12340`). Les sommes et variations monétaires utilisent des entiers ; seules les proportions, statistiques et coordonnées des graphiques emploient des nombres flottants.

- **Solde** = revenus comptabilisés − dépenses comptabilisées jusqu’à la date de calcul.
- **Disponible** = solde − réservations nettes d’objectifs à cette date.
- **Épargne nette du mois** = revenus du mois − dépenses du mois.
- Une réservation déplace une disponibilité existante : elle ne crée ni dépense ni revenu.
- Le revenu de référence du profil n’est pas un revenu automatiquement comptabilisé.
- Les opérations planifiées sont exclues du solde et des statistiques réelles. Leur confirmation passe par l’éditeur.
- La devise ne peut changer que sur un registre vide : aucune conversion ou réinterprétation silencieuse des montants.

## Algorithmes explicables

**Prévision.** Sur 3 à 6 mois complets consécutifs : `prévision = Σ(i × dépenses_i) / Σ(i)`, avec des poids croissants du mois ancien vers le récent. Le mois actif est exclu ; les mois sans opérations à l’intérieur de la période observée valent zéro. Les catégories avec un historique insuffisant n’affichent aucune prévision. Avec 6 mois, la variation mensuelle absolue moyenne est un indicateur descriptif d’incertitude, sans promesse de probabilité.

**Santé financière.** Cinq composantes normalisées entre 0 et 1 : épargne (30 %), respect des budgets (25 %), stabilité (15 %), réserve hors objectifs (20 %) et charges récurrentes comptabilisées (10 %). Les facteurs inconnus sont exclus et les poids renormalisés. La formule détaillée est visible dans l’application et dans [ARCHITECTURE.md](docs/ARCHITECTURE.md).

**Anomalies.** Les montants sont comparés aux dépenses antérieures de la même catégorie par médiane/MAD, avec au moins 5 observations. Des règles distinctes signalent les montants identiques rapprochés, le rythme quotidien et les journées atypiques. Une alerte ne qualifie jamais une opération de fraude.

**Simulation.** L’achat ou le revenu reste hypothétique. La fin de mois utilise l’historique disponible ; à défaut, une extrapolation du mois après 7 jours calendaires avec dépenses. Aucune recette future non enregistrée n’est supposée. Le risque compare le solde disponible après scénario aux réservations et au seuil de vigilance de 20 % du disponible initial.

**Coach.** Un moteur déterministe reconnaît des intentions françaises et consulte le registre courant. Il ne contacte aucune API et annonce ses limites lorsqu’une question n’est pas reconnue.

## Tests et vérification

```powershell
dart format --output=none --set-exit-if-changed lib test integration_test tool
flutter analyze
flutter test --coverage
flutter test integration_test/app_test.dart --no-uninstall
```

Pour régénérer les captures des widgets :

```powershell
flutter test test/widget_test.dart --dart-define=CAPTURE_SCREENSHOTS=true
```

Le [rapport de validation](docs/VALIDATION.md) distingue les résultats réellement exécutés, les tentatives de compilation et les vérifications natives restantes. **Aucun build iOS n’est déclaré validé sous Windows.**

Sur Android, utiliser de préférence `.\tool\moneymind.ps1 integration`. Le lanceur prépare **MoneyMind Test**, avec un identifiant distinct (`tn.moneymind.moneymind.integration`), avant de lancer Flutter et impose `--no-uninstall`. Cette préparation évite que Flutter réutilise l’identité d’un ancien APK pour son nettoyage. Le test utilise une base temporaire. Sur un téléphone Xiaomi/MIUI, garder l’écran déverrouillé et confirmer l’installation USB. Le [guide d’installation](docs/INSTALLATION.md#installation-refusée-sur-xiaomi--miui) explique les refus `INSTALL_FAILED_USER_RESTRICTED`.

Sous Windows, arrêtez `flutter run` avec **Ctrl+C** ou le débogage VS Code avec **Maj+F5** avant les tests. Le lanceur suivant évite le chevauchement des commandes lancées avec lui et détecte les compilations MoneyMind déjà actives :

```powershell
.\tool\moneymind.ps1 check
.\tool\moneymind.ps1 screenshots
.\tool\moneymind.ps1 demo
```

Pour Android, démarrez un émulateur ou connectez un téléphone puis utilisez `.\tool\moneymind.ps1 integration` ou `.\tool\moneymind.ps1 run`. Le lanceur sélectionne l’unique appareil Android connecté. En cas de DLL verrouillée ou de ressources de build incomplètes, voir le [dépannage Windows](docs/INSTALLATION.md#dépannage-powershell-dll-et-ressources-android).

Si une session Flutter reste ouverte, `status` indique son PID. Le lanceur attend 10 secondes pour laisser finir les processus transitoires. Pour interrompre explicitement les sessions Flutter de ce projet avant de vérifier ou de capturer :

```powershell
.\tool\moneymind.ps1 status
.\tool\moneymind.ps1 check -StopRunning
.\tool\moneymind.ps1 screenshots -StopRunning
```

`-StopRunning` ferme les sessions de développement concernées. Il ne faut pas relancer `flutter run` ou F5 pendant les vérifications. Les erreurs de session active indiquent les PID et une commande de reprise, avec un code de retour 1 et un message court.

## Démonstration universitaire

Le mode démo est facultatif et porte un bandeau permanent. Le générateur charge six mois complets et le mois actif, avec revenus, dépenses, budgets, objectif et rappel. Un export prêt à importer est fourni dans [demo/moneymind-demo.json](demo/moneymind-demo.json).

```powershell
flutter test tool/generate_demo_test.dart
```

Voir le [scénario de soutenance de 7 minutes](docs/DEMO.md). Quitter la démonstration consiste à exporter si nécessaire puis réinitialiser depuis le profil et créer un registre vide.

## Confidentialité et limites

Le PIN est dérivé par PBKDF2-HMAC-SHA256 avec sel aléatoire (120 000 itérations). Sel et dérivé sont stockés dans un seul enregistrement du coffre système. La base SQLite et les reçus sont dans le stockage privé de l’application. **Le PIN contrôle l’interface ; il ne chiffre pas la base SQLite.** L’export JSON est lisible et exclut le PIN et les images. À l’import, les chemins de reçus externes sont ignorés et les réglages biométriques/notifications ne sont pas activés depuis un fichier.

L’OCR latin dépend de la qualité du reçu et ne lit pas l’arabe. Ses suggestions exigent une validation humaine. Les notifications dépendent des permissions et des règles du système ; les rappels d’échéance sont programmés à 9 h locale avec livraison Android approximative. Les analyses de budget/anomalies s’exécutent à l’ouverture et après modification, sans service d’arrière-plan permanent. Les 50 prochaines échéances au maximum sont programmées.

L’ensemble du registre est actuellement chargé en mémoire et les analyses robustes peuvent être quadratiques. Ce choix convient à une démonstration personnelle ; pagination SQL et agrégations incrémentales sont à prévoir pour de grands historiques. La comparaison des périodes d’analyse indique que le mois actif est partiel. Le score historique est recalculé à partir des données actuelles datées, sans prétendre conserver un audit immuable de scores passés.

Le projet contient les configurations Android/iOS. La validation sur téléphone, les permissions réelles, l’accessibilité avec lecteur d’écran et la signature de distribution restent des étapes distinctes. Le profil release Android utilise encore la clé debug du modèle Flutter : il est destiné à une démonstration locale et doit recevoir une vraie configuration de signature avant publication.

## Améliorations possibles

Localisations anglais/arabe et RTL, SQLCipher avec gestion de clé dédiée, sauvegardes chiffrées incluant les reçus, accessibilité auditée sur appareil, budgets reportables, récurrences autres que mensuelles, historique immuable des scores et évaluation des prévisions par validation chronologique. Un éventuel backend LLM ou de synchronisation devra constituer un module séparé et explicitement activé.

Références : [Flutter](https://docs.flutter.dev/install), [Drift](https://pub.dev/packages/drift), [ML Kit pour Flutter](https://pub.dev/packages/google_mlkit_text_recognition), [authentification locale](https://pub.dev/packages/local_auth).
