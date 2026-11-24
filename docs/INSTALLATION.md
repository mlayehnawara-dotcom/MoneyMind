# Installation Windows, VS Code et Android

## Outils manquants

Les commandes suivantes sont des instructions d’installation, pas des installations déjà effectuées par le projet. Exécuter PowerShell puis installer les outils absents :

```powershell
winget install --id Git.Git -e --source winget
winget install --id Microsoft.VisualStudioCode -e --source winget
winget install --id Google.AndroidStudio -e --source winget
winget install --id EclipseAdoptium.Temurin.17.JDK -e --source winget
```

Si Flutter n’est pas installé :

```powershell
New-Item -ItemType Directory -Path "$env:USERPROFILE\develop" -Force
git clone --branch stable https://github.com/flutter/flutter.git "$env:USERPROFILE\develop\flutter"
$env:Path += ";$env:USERPROFILE\develop\flutter\bin"
flutter --version
```

Ajouter ensuite `%USERPROFILE%\develop\flutter\bin` au `Path` utilisateur via les paramètres Windows et rouvrir le terminal. Un Flutter stable antérieur à 3.47.8 devra être mis à niveau pour les dépendances verrouillées de ce projet :

```powershell
flutter channel stable
flutter upgrade
```

Les ressources [d’installation Flutter](https://docs.flutter.dev/install) et de [configuration Android](https://docs.flutter.dev/platform-integration/android/setup) font référence pour les variations d’outillage.

## SDK Android

Ouvrir Android Studio une fois, terminer son assistant, puis dans **SDK Manager** installer Android SDK Platform 36, Build-Tools 36.0.0, Platform-Tools, Android SDK Command-line Tools (latest) et Android Emulator. Le JDK sélectionné doit être compatible avec Gradle/AGP ; JDK 17 est celui utilisé pour la tentative de compilation locale.

Avec le SDK dans son emplacement Windows habituel :

```powershell
flutter config --android-sdk "$env:LOCALAPPDATA\Android\Sdk"
& "$env:LOCALAPPDATA\Android\Sdk\cmdline-tools\latest\bin\sdkmanager.bat" "platform-tools" "platforms;android-36" "build-tools;36.0.0" "emulator" "system-images;android-36;google_apis;x86_64"
flutter doctor --android-licenses
flutter doctor -v
```

Accepter les licences de façon interactive. Si `flutter doctor` sélectionne un JDK différent de celui attendu, utiliser le chemin réel de son installation :

```powershell
flutter config --jdk-dir "C:\Program Files\Eclipse Adoptium\jdk-17.0.20.101-hotspot"
```

Ce chemin correspond au poste utilisé pour le développement ; il peut être différent sur un autre ordinateur.

## Émulateur

Dans Android Studio, **Device Manager → Create virtual device**, choisir un téléphone puis une image API 36 Google APIs. Activer la virtualisation matérielle dans le BIOS si nécessaire. La création en ligne de commande est également possible après installation de l’image :

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\cmdline-tools\latest\bin\avdmanager.bat" create avd --name MoneyMind_API_36 --package "system-images;android-36;google_apis;x86_64" --device pixel_7
flutter emulators
flutter emulators --launch MoneyMind_API_36
flutter devices
```

Si `pixel_7` n’existe pas dans la version locale, obtenir les identifiants disponibles avec `avdmanager.bat list device`. Lancer ensuite l’application avec l’identifiant Android affiché par Flutter, par exemple :

```powershell
flutter run -d emulator-5554
```

## Téléphone physique

Activer les options développeur et le débogage USB sur le téléphone, connecter le câble et accepter l’empreinte RSA.

```powershell
adb devices
flutter devices
flutter run
```

Si Flutter propose plusieurs appareils, sélectionner le téléphone Android. Pour cibler un appareil avec `-d`, recopier son identifiant réel depuis `flutter devices`, sans chevrons. Dans PowerShell, `<identifiant-du-telephone>` provoque une erreur de syntaxe et ne constitue pas une commande exécutable.

Le minimum Android du projet est API 24. Le capteur biométrique est facultatif ; un PIN local reste utilisable. La permission de notifications est demandée uniquement lorsque l’utilisateur active cette option dans le profil. La caméra et la bibliothèque photo sont utilisées via les sélecteurs système.

### Installation refusée sur Xiaomi / MIUI

`INSTALL_FAILED_USER_RESTRICTED: Install canceled by user` signifie que l’appareil a refusé l’installation. Un APK peut être compilé correctement alors que le test n’a pas encore démarré. Sur le Xiaomi MIUI 14 contrôlé ici, le téléphone était verrouillé lors du diagnostic.

1. Déverrouiller le téléphone et garder l’écran allumé pendant la compilation et l’installation.
2. Valider **Installer** ou **Autoriser** lorsque la confirmation d’installation USB de **MoneyMind Test** apparaît.
3. Si le refus persiste, vérifier **Installer via USB** dans **Paramètres → Paramètres supplémentaires → Options développeur**. Les intitulés peuvent varier selon la version de MIUI. Voir les instructions de connexion Xiaomi du [support ASUS](https://www.asus.com/fi/support/faq/1050468/) et la gestion des autorisations USB du [support Xiaomi](https://www.mi.com/global/support/faq/details/KA-503738/).

Lancer ensuite, avec l’identifiant réel du téléphone donné par `flutter devices` :

```powershell
.\tool\moneymind.ps1 integration -StopRunning
```

Si plusieurs appareils Android sont connectés, ajouter `-Device` et l’identifiant du téléphone. L’application Android de test utilise **`tn.moneymind.moneymind.integration`**, nommée **MoneyMind Test**. L’application normale utilise **`tn.moneymind.moneymind`**. Le lanceur prépare l’APK de test avant de démarrer Flutter et passe systématiquement **`--no-uninstall`** pour désactiver la désinstallation automatique après le test.

L’identifiant séparé est appliqué par la détection de la cible `integration_test`/du listener Flutter dans Gradle ; le lanceur le demande aussi explicitement. **L’identifiant Gradle seul ne protège pas d’un ancien APK mis en cache par Flutter.** Avec Flutter 3.47, l’outil peut conserver l’identité de cet APK avant de compiler le test et l’utiliser à la fin pour désinstaller l’application. Ne pas utiliser la commande d’intégration brute sans `--no-uninstall`. Préférer le lanceur, qui prépare aussi le bon APK initial.

L’APK généré dans le dossier de build correspond à la dernière commande exécutée : après un test, utiliser `flutter run` ou reconstruire `lib/main.dart` pour obtenir l’application normale. Le lanceur conserve volontairement MoneyMind Test installé après le test ; il ne désinstalle aucune application dans son nettoyage.

Une erreur `DELETE_FAILED_INTERNAL_ERROR` après une installation refusée peut concerner le nettoyage du test. Ne pas désinstaller l’application normale MoneyMind pour contourner un refus d’installation USB. Aucun réglage de sécurité du téléphone n’est modifié automatiquement par le lanceur.

## VS Code

```powershell
code --install-extension Dart-Code.dart-code
code --install-extension Dart-Code.flutter
code .
```

Choisir le téléphone/émulateur en bas de fenêtre et lancer **MoneyMind · Debug** avec F5. `.vscode/launch.json` fournit les configurations debug et profile. En développement, le hot reload conserve l’état ; un redémarrage complet vérifie réellement la persistance et le verrouillage initial.

## Compilation et tests

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test tool
flutter analyze
flutter test --coverage
flutter test integration_test/app_test.dart --no-uninstall -d emulator-5554
flutter build apk --debug
```

L’APK debug attendu est `build/app/outputs/flutter-apk/app-debug.apk`. Il ne faut pas annoncer sa disponibilité tant que la commande n’a pas réussi. L’installation manuelle, après une compilation réussie :

```powershell
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Les builds release doivent recevoir une clé de signature de distribution personnelle. Ne committer aucun keystore ou mot de passe.

## Dépannage PowerShell, DLL et ressources Android

Copier uniquement les lignes des blocs de commandes. Les préfixes `PS C:\...>` et `>>` sont affichés par PowerShell ; les messages `Flutter failed...`, `for the current user` et `All tests passed!` sont des résultats, pas des commandes. Les recoller dans le terminal produit des erreurs de syntaxe comme `UnexpectedToken`. Si l’invite devient `>>`, appuyer sur **Ctrl+C**, puis saisir une commande propre.

Ne pas lancer les tests, `flutter clean` et une compilation Android simultanément dans le même projet. Ils partagent `build/` : une DLL peut être encore utilisée et des ressources peuvent disparaître pendant la compression Android. Arrêter `flutter run` avec **Ctrl+C** ou la session de débogage VS Code avec **Maj+F5** avant de lancer une vérification.

Le lanceur Windows utilise un verrou pour les commandes lancées avec lui, attend brièvement la libération de SQLite et jusqu’à 10 secondes pour la fermeture d’une session Flutter précédente. Une application en débogage conserve son compilateur : la session reste donc détectée même lorsqu’elle attend une interaction. Le lanceur affiche les PID concernés et un message court, sans trace PowerShell complète.

Pour identifier la session puis autoriser son arrêt avant les tests :

```powershell
.\tool\moneymind.ps1 status
.\tool\moneymind.ps1 check -StopRunning
```

L’option `-StopRunning` arrête explicitement les commandes Flutter rattachées au projet et leurs processus enfants. Leur identité est revérifiée avant l’arrêt ; les daemons Gradle/Kotlin partagés sont conservés. Cette option n’efface aucune base et ne change aucun droit Windows. Sans cette option, le lanceur laisse la session active en place et retourne le code 1. `status` reste disponible même lorsqu’une autre commande du lanceur est active.

Pour les captures, la même option est disponible :

```powershell
.\tool\moneymind.ps1 screenshots -StopRunning
```

Le lanceur ne peut pas empêcher une commande Flutter brute ou F5 démarrée ensuite dans un autre terminal : conserver une seule opération à la fois.

Générer la démo :

```powershell
.\tool\moneymind.ps1 demo
```

Vérifier le projet, puis régénérer les captures :

```powershell
.\tool\moneymind.ps1 check
.\tool\moneymind.ps1 screenshots
```

Nettoyer les fichiers générés, restaurer les dépendances et exécuter les tests avec la génération de démo :

```powershell
.\tool\moneymind.ps1 repair
```

Tester ou démarrer sur l’unique appareil Android connecté :

```powershell
.\tool\moneymind.ps1 integration
.\tool\moneymind.ps1 run
```

Avec plusieurs appareils Android, ajouter par exemple `-Device emulator-5554`, seulement si cet identifiant apparaît dans `flutter devices`. Si une stratégie PowerShell bloque le script local, utiliser pour cette invocation :

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tool\moneymind.ps1 demo
```

Une erreur sur `sqlite3.dll` ne prouve pas un défaut de permissions. Commencer par libérer les processus du projet ; ne pas utiliser un arrêt global de tous les processus Java/Dart. Le message `SDK XML versions up to 3 ... version 4` est un avertissement d’outillage : examiner la première véritable erreur Gradle avant de changer les SDK ou les dépendances.

## Dépannage réseau et Java

La première compilation télécharge Gradle, AGP et les artefacts Maven/Google. Le wrapper fixe Gradle 9.7.1 (distribution `bin`), avec AGP 9.1.0. En cas de blocage, vérifier l’accès à `services.gradle.org`, `dl.google.com`, `repo.maven.apache.org`, `storage.googleapis.com` et `plugins.gradle.org`, ainsi que le proxy Java de l’établissement. Le succès de `flutter pub get` ne prouve pas que ces dépôts sont accessibles.

```powershell
java --version
flutter doctor -v
Test-NetConnection services.gradle.org -Port 443
Test-NetConnection dl.google.com -Port 443
flutter build apk --debug -v
```

Une tentative en mode offline échoue si les versions précises d’AGP/Gradle ne sont pas déjà présentes dans le cache. Ne pas remplacer arbitrairement les versions de dépendances pour faire passer un build hors ligne.

Un cache Maven facultatif est prévu dans `android/.local-maven/`, limité aux artefacts `io.flutter` et ignoré par Git. Sur le poste réparé, le moteur x86-64 officiel de Flutter a été récupéré depuis `storage.googleapis.com/download.flutter.io` et son empreinte MD5 comparée au `x-goog-hash` officiel avant utilisation. Ce cache évite de retélécharger ce gros artefact sur ce poste ; les autres ordinateurs utilisent normalement les dépôts Flutter/Google à la première compilation. Ce cache contient des binaires de développement, jamais des données du registre.

## iOS

Le dossier `ios/`, les descriptions d’autorisations et les entitlements Keychain de Debug/Profile/Release sont fournis. La cible minimale est iOS 15 ; les plugins actuels utilisent Swift Package Manager. Sur **macOS avec Xcode et les outils de signature configurés** :

```bash
flutter pub get
flutter doctor -v
flutter devices
flutter run
flutter build ios --no-codesign
```

Ces commandes iOS ne sont pas validées sur le poste Windows. Aucun paquet iOS signé ni publication App Store n’est fourni.
