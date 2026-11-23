# Validation et état de livraison

Poste : Windows, Flutter 3.47.8 stable, Dart 3.13.7, JDK 17.0.20.1. Date de référence : 23 novembre 2026, Africa/Tunis.

## Exécutions constatées

| Vérification | Résultat |
| --- | --- |
| Initialisation Android/iOS | `flutter create --project-name moneymind --org tn.moneymind --platforms android,ios --no-pub .` : réussie |
| Dépendances | `flutter pub get` : réussi, versions résolues dans `pubspec.lock` |
| Analyse statique | `flutter analyze` : aucune erreur ou observation lors de la dernière exécution consignée |
| Tests du cœur et du dépôt | 39 tests exécutés avec succès avant ajout des tests de sécurité/widgets |
| Suite complète finale | **54 tests exécutés avec succès**, avec `flutter test --coverage --dart-define=CAPTURE_SCREENSHOTS=true --reporter expanded` |
| Couverture Dart | 2 430 lignes couvertes sur 3 217 mesurées, soit environ **75,5 %**, issue de `coverage/lcov.info` ; ne mesure pas les comportements natifs |
| Layout/navigation | Tests de widgets réussis à 320, 768 et 1440 px ; toutes les destinations secondaires testées à 320 px ; navigation principale et onboarding |
| Formulaires de transactions | Ajout, modification de montant/libellé et suppression depuis les vrais écrans, avec vérification SQLite et rafraîchissement : réussis |
| Captures | Quatre PNG issus du rendu réel des widgets Flutter, sans émulateur ; aucune prétention de capture d’appareil |
| Persistance | Test d’une base SQLite en fichier temporaire, fermeture, réouverture et lecture : réussi |
| Build Android par Flutter | Tenté ; téléchargement Gradle bloqué en lecture réseau, interrompu après environ 397 s, aucun APK validé |
| Alternative Gradle en cache, offline | Échec : plugin Android `com.android.application:9.1.0` absent du cache |
| Configuration Gradle en ligne | Les plugins Android ont ensuite été téléchargés et configurés ; une première commande directe a échoué sur des options `-D` scindées par PowerShell, sans produire d’APK |
| Nouvelle tentative Flutter/Gradle 9.7.1 | Wrapper `bin` en cache utilisé ; nouvelles tentatives de téléchargement d’artefacts HTTPS, fichiers temporaires restant à zéro octet et attente en lecture SSL constatée. Tentative interrompue après environ 3 minutes malgré des délais HTTP de 15 s ; aucun APK produit |
| Configuration Apple | Descriptions d’autorisations, entitlements Keychain sur les trois configurations et icônes MoneyMind fournis ; XML vérifié, aucune compilation Xcode exécutée |
| Test d’intégration appareil | Source fournie ; non exécuté, aucun appareil Android connecté ni AVD existant au contrôle initial |
| Build iOS | Non exécuté : poste Windows, absence de macOS/Xcode |

Les fichiers `analysis-results.log`, `test-results.log`, `widget-results.log` et `android-*.log`, lorsqu’ils sont présents localement, contiennent les sorties de travail et sont ignorés par Git. L’analyse finale annonce `No issues found!`. La suite finale annonce `00:12 +54: All tests passed!`.

Les contrôles supplémentaires couvrent les seuils quotidiens d’anomalies, l’exclusion des opérations planifiées et la précision EUR au niveau du dépôt. Le test compact a révélé un débordement de 7,8 px dans l’en-tête du simulateur ; le texte a été rendu flexible et la vérification a ensuite réussi. Les quatre captures ont été régénérées lors de la suite finale.

Le formatage final a vérifié 46 fichiers Dart sans changement. Les icônes iOS sont dérivées de la géométrie vectorielle Android, avec le script Windows `tool/generate_app_icons.ps1`. Les ressources XML ont été parsées, mais ce contrôle ne remplace ni la compilation Android, ni les outils de signature Apple.

## Déroulé des phases

| Phase | Fichiers/domaines | Vérification effectuée |
| --- | --- | --- |
| 1 — Initialisation | Projets Android/iOS, pubspec, lockfile, VS Code | Scaffold créé, dépendances résolues, diagnostic Flutter réalisé |
| 2 — Design/navigation | Thème, widgets partagés, GoRouter, splash, onboarding, PIN | Formatage et analyse ; les tests de widgets ont révélé puis permis de corriger l’Overlay d’onboarding et des débordements |
| 3 — SQLite/CRUD | Schéma version 1, modèles, dépôt, éditeur, recherche et filtres | Tests CRUD, dates invalides, contraintes FK, exactitude des montants et réouverture SQLite |
| 4 — Dashboard/budgets/épargne | Accueil, budgets, objectifs, contributions, récurrents | Tests seuils, absence de double comptage, retraits, cascade et échéances de fin de mois |
| 5 — Intelligence/analyses | Forecast, score, MAD, recommandations, graphiques | Jeux de données connus, historique insuffisant, moyennes pondérées, score documenté et anomalies |
| 6 — Simulation/coach | Moteurs purs et écrans dédiés | Scénarios sans mutation, estimation absente sans historique, intentions et montants français |
| 7 — Reçus/notifications | Picker/ML Kit, parseur, revue humaine, alertes natives et récepteurs Android | Parseur testé, code analysé ; validation caméra/OS à faire sur appareil |
| 8 — Finition/documentation | Français, formats TND/EUR/USD, thèmes, polices, tests, README, UML et guides | Analyse, tests et captures de widgets ; pas de build iOS annoncé |

## Validation native restante

- Compiler et installer un APK après résolution de l’accès Gradle/Maven/Google.
- Exécuter `flutter test integration_test/app_test.dart` avec la base de test isolée, en sélectionnant l’appareil Android connecté.
- Vérifier caméra, sélection photo, ticket latin lisible, erreur de ticket flou et correction des champs.
- Vérifier le coffre système, la pause après erreurs, le retour après arrière-plan et le capteur biométrique réel.
- Vérifier accord/refus de permission de notifications, livraison d’un rappel, redémarrage Android, suppression/modification d’une échéance et désactivation globale.
- Vérifier export/import via les sélecteurs système et suppression des reçus lors de la réinitialisation.
- Sur macOS, compiler et exécuter la même matrice sur iOS ; préparer une signature de distribution avant publication.

Les plugins natifs sont implémentés mais leur simple analyse Dart et les tests de stockage sécurisé simulé ne prouvent pas le comportement du système Android/iOS.
