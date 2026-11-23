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
flutter test integration_test/app_test.dart -d emulator-5554
flutter build apk --debug
```

L’APK debug attendu est `build/app/outputs/flutter-apk/app-debug.apk`. Il ne faut pas annoncer sa disponibilité tant que la commande n’a pas réussi. L’installation manuelle, après une compilation réussie :

```powershell
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Les builds release doivent recevoir une clé de signature de distribution personnelle. Ne committer aucun keystore ou mot de passe.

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
