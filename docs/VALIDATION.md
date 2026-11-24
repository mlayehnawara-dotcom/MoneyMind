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
| Build Android par Flutter | Initialement bloqué ; **build et installation du test Android réussis le 24 novembre**, voir la revalidation ci-dessous |
| Alternative Gradle en cache, offline | Échec : plugin Android `com.android.application:9.1.0` absent du cache |
| Configuration Gradle en ligne | Les plugins Android ont ensuite été téléchargés et configurés ; une première commande directe a échoué sur des options `-D` scindées par PowerShell, sans produire d’APK |
| Nouvelle tentative Flutter/Gradle 9.7.1 | Wrapper `bin` en cache utilisé ; nouvelles tentatives de téléchargement d’artefacts HTTPS, fichiers temporaires restant à zéro octet et attente en lecture SSL constatée. Tentative interrompue après environ 3 minutes malgré des délais HTTP de 15 s ; aucun APK produit |
| Configuration Apple | Descriptions d’autorisations, entitlements Keychain sur les trois configurations et icônes MoneyMind fournis ; XML vérifié, aucune compilation Xcode exécutée |
| Test d’intégration appareil | **1 test réussi le 24 novembre 2026**, sur émulateur Android 17/API 37 x86-64 ; appareil physique non testé |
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

## Revalidation Windows et Android du 24 novembre 2026

Les essais de l’utilisateur ont révélé des erreurs PowerShell après collage des invites et messages d’erreur, ainsi que des accès concurrents aux fichiers de build. Des commandes `flutter run` du projet étaient encore actives pendant les vérifications ; seules les branches de processus rattachées à MoneyMind ont été arrêtées. Aucun droit Windows ni donnée applicative n’a été réinitialisé.

| Vérification | Résultat réellement observé |
| --- | --- |
| Nettoyage | `flutter clean`, puis `flutter pub get` : réussis |
| Tests + démo + captures | `flutter test test tool/generate_demo_test.dart --dart-define=CAPTURE_SCREENSHOTS=true --reporter expanded` : **55 tests réussis** |
| Démo isolée | `flutter test tool/generate_demo_test.dart` et lanceur `demo` : réussis à plusieurs reprises |
| Lanceur `check` | Analyse sans problème et **54 tests réussis** |
| Exclusion mutuelle | Une seconde commande du lanceur a été refusée pendant l’intégration ; verrou relâché en fin d’exécution |
| Artefact moteur Flutter | JAR x86-64 de 120 110 430 octets récupéré depuis le dépôt officiel ; MD5 `50c2f6b2ec5358817920460545d0e240` conforme au `x-goog-hash`/ETag HTTPS |
| APK principal | `gradlew -p android --offline :app:assembleDebug -Ptarget=lib/main.dart -Ptarget-platform=android-x64` : **BUILD SUCCESSFUL**, APK debug x86-64 produit |
| Compression Android | `:app:compressDebugAssets` a réussi lors de la reconstruction isolée |
| Installation/lancement | `adb install -r` : **Success** ; `am start -W` : **Status: ok** ; onboarding visible et capture ADB conservée |
| Intégration Android | Lanceur `integration -Device emulator-5554` : build Flutter réussi en 76,8 s, installation réussie et **1 test réussi** en 10 s |
| Persistance native | Le test a ajouté une opération via le formulaire, navigué, fermé SQLite, rouvert le fichier et vérifié la description sauvegardée |

L’intégration utilise une base temporaire isolée. L’APK principal a ensuite été réinstallé pour remplacer l’application de test, sans effacement des données. La [capture Android réelle](screenshots/onboarding-android.png) vérifie l’affichage initial. Le cache facultatif `android/.local-maven/` est ignoré par Git ; aucun JAR moteur ou APK n’est publié dans les sources.

Le lanceur `tool/moneymind.ps1` propose `check`, `screenshots`, `demo`, `repair`, `integration`, `run` et `status`. Il sérialise ses propres commandes, détecte les compilateurs du projet déjà actifs et vérifie la disponibilité de la DLL SQLite. Il attend 10 secondes pour les processus en cours de fermeture ; `-StopRunning` permet d’interrompre explicitement les sessions Flutter rattachées au projet. Les daemons Gradle/Kotlin sont exclus de l’arrêt. Il ne peut pas empêcher une commande Flutter brute ou F5 démarrée ensuite ; les commandes doivent rester séquentielles.

### Vérification de la reprise après blocage

Un test Flutter a été volontairement démarré avec `--start-paused`. `status` a identifié sa commande parente. Le lancement d’une capture sans option d’arrêt a attendu puis renvoyé le code 1, les PID et une commande de reprise ; aucune trace `CategoryInfo`/`FullyQualifiedErrorId` n’a été produite par le lanceur. Cette interruption contrôlée ne compte pas comme un test fonctionnel réussi.

`check -StopRunning` a ensuite fermé cette session, produit une analyse sans problème et exécuté **54 tests avec succès**. Une nouvelle commande `flutter run` était active lors de la demande suivante : `screenshots -StopRunning` l’a fermée et les **8 tests de widgets ont réussi**, avec régénération des captures. Le daemon Gradle déjà présent a été conservé. Les messages attendus sont écrits en une ligne et le lanceur termine avec le code 1 lorsqu’il refuse une opération.

### Incident d’installation MIUI et protection de l’application normale

Sur le Xiaomi M2010J19SG, Android 12 / MIUI 14, l’APK a été compilé mais l’installation du test a été refusée (`INSTALL_FAILED_USER_RESTRICTED`). Le téléphone était initialement verrouillé. Une relance après déverrouillage a affiché l’activité de confirmation MIUI puis a encore été refusée.

Une première modification d’identifiant Gradle seule n’a pas suffi à protéger l’application normale : dans Flutter 3.47.8, `IntegrationTestTestDevice` conserve l’objet application lu depuis l’APK en cache **avant** la reconstruction. Son nettoyage peut donc désinstaller cet ancien identifiant, avec `uninstall=true` par défaut, même après un échec d’installation du nouvel APK. L’application normale a été constatée absente après cette tentative. **Ses anciennes données locales n’ont pas été restaurées ; leur récupération ne peut pas être annoncée sans export antérieur.**

L’APK normal ARM64 conservé a ensuite été réinstallé directement avec l’accord et la confirmation du propriétaire : ADB a annoncé `Success`, le paquet normal est revenu, son activité était au premier plan et le rendu graphique a produit des images. La réinstallation de l’application ne prouve pas la récupération de ses données précédentes.

Le lanceur corrigé prépare maintenant l’APK **MoneyMind Test** (`tn.moneymind.moneymind.integration`) **avant** d’appeler Flutter test et ajoute toujours **`--no-uninstall`**. L’application normale conserve l’identifiant `tn.moneymind.moneymind`. Les deux APK ont été compilés et leur identifiant, libellé et activité vérifiés avec `aapt dump badging`. Aucun réglage de sécurité MIUI n’a été changé automatiquement.

La vérification de protection a utilisé l’émulateur et un fichier témoin placé dans le répertoire privé de l’application normale. Une première exécution a été interrompue par la déconnexion de l’émulateur ; après redémarrage, le paquet normal et son témoin étaient encore présents. La relance avec l’APK de test déjà préparé et `--no-uninstall` a ensuite produit **1 test d’intégration réussi en 7 s**, après un build de 56,6 s. Le paquet normal, son fichier témoin inchangé et le paquet de test ont tous été retrouvés à la fin.

Cette vérification confirme la séparation et la conservation des données sur l’émulateur. Le test d’intégration complet sur le téléphone physique n’est pas déclaré réussi : son installation a été refusée. Utiliser le lanceur ou une commande explicitement munie de `--no-uninstall` pour les prochains essais.

Une copie GitHub propre, sans fichiers modifiés ou non suivis, avait été clonée par erreur dans `MoneyMind/MoneyMind`. Elle a été préservée hors du projet dans `C:\Users\LENOVO\Desktop\MoneyMind-copie-github-20261124` pour éviter deux projets imbriqués. Aucune source de cette copie n’a été supprimée.

## Validation native restante

- Achever l’intégration sur le Xiaomi après confirmation de l’installation USB de MoneyMind Test ; l’APK normal ARM64 a été compilé et réinstallé, mais le test physique n’a pas démarré.
- Vérifier caméra, sélection photo, ticket latin lisible, erreur de ticket flou et correction des champs.
- Vérifier le coffre système, la pause après erreurs, le retour après arrière-plan et le capteur biométrique réel.
- Vérifier accord/refus de permission de notifications, livraison d’un rappel, redémarrage Android, suppression/modification d’une échéance et désactivation globale.
- Vérifier export/import via les sélecteurs système et suppression des reçus lors de la réinitialisation.
- Sur macOS, compiler et exécuter la même matrice sur iOS ; préparer une signature de distribution avant publication.

Les plugins natifs sont implémentés mais leur simple analyse Dart et les tests de stockage sécurisé simulé ne prouvent pas le comportement du système Android/iOS.
