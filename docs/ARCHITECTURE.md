# Architecture technique

## Flux de données

```mermaid
flowchart LR
    UI[Widgets par fonctionnalité] --> C[LedgerController / Riverpod]
    C --> R[LedgerRepository]
    R --> D[MoneyDatabase / Drift]
    D --> S[(SQLite local)]
    C --> I[Instantané Ledger]
    I --> E[Moteurs explicables]
    E --> UI
    C --> N[Notifications locales]
    UI --> O[OCR / image picker]
    UI --> A[SecurityService / coffre système]
```

Les écrans restent dans `features/`. Les composants partagés sont dans `core/widgets/`, le design dans `core/theme/`, les moteurs purs dans `intelligence/`. Le coach et l’analyse de reçus possèdent chacun leur moteur indépendant de l’interface. Les petits modules ne sont pas artificiellement divisés en trois couches vides.

Le point de composition est `core/providers.dart`. L’ouverture utilise `drift_flutter`, avec le répertoire de support privé et une connexion native en arrière-plan. Le dépôt ne dépend pas des widgets. Les tests remplacent l’exécuteur par SQLite en mémoire ou par un fichier temporaire.

## Persistance et atomicité

Les migrations SQL sont dans `data/database/database.dart`, version 1. Les noms de tables sont internes au dépôt et les valeurs sont liées par paramètres. Les clés étrangères sont activées à chaque ouverture. Les budgets sont uniques par catégorie/mois ; une occurrence récurrente possède une clé unique pour empêcher son double enregistrement.

La création d’une opération récurrente, le règlement et l’avance d’échéance, une réservation et l’import complet utilisent des transactions SQLite. Un import échoué restaure le registre initial par rollback. Les doublons d’identifiants, les montants négatifs interdits, l’historique d’épargne négatif, les devises et les liens inexistants sont refusés. Les événements d’alerte sont conservés même après traitement pour éviter leur répétition.

`LedgerController.mutate` ne publie un nouvel état qu’après persistance. Un échec de notification n’annule pas un enregistrement financier réussi ; l’alerte reste dans SQLite. Le rechargement réconcilie les alertes devenues caduques après modification/suppression.

## Modèle monétaire

Un entier représente 1/1000 de la devise du registre. Pour EUR/USD, le dépôt impose un multiple de 10 afin de ne jamais masquer de millième à l’affichage. Les plafonds unitaires sont de 1 milliard d’unités monétaires. Les débits et crédits ont un montant positif ; le type porte le sens. Les contributions d’objectif sont signées.

Les calculs du registre, du forecast pondéré, des budgets, des réservations et des changements simulés utilisent des entiers. Les divisions statistiques et d’affichage sont identifiées : score, coefficients de variation, seuil MAD, proportions, graphiques et indicateurs compacts.

## Score documenté

Chaque facteur est borné dans `[0,1]`. `clamp(x)` désigne cette borne.

| Facteur | Poids | Formule |
| --- | ---: | --- |
| Épargne | 30 | `clamp(((revenus − dépenses) / revenus) / 0,20)` |
| Budgets | 25 | `clamp(1 − Σ max(0, dépenses_c − plafond_c) / Σ plafonds)` |
| Stabilité | 15 | `clamp(1 − écart_type_population / moyenne)` sur 3 à 6 mois complets |
| Réserve | 20 | `clamp(disponible / (3 × dépenses_mensuelles_moyennes))` |
| Récurrents | 10 | `clamp(1 − dépenses_récurrentes_comptabilisées / revenus_du_mois)` |

`Score = arrondi(100 × Σ(poids × facteur) / Σ(poids disponibles))`. Un revenu nul, aucun budget ou un historique trop court retire le facteur concerné. Si aucun facteur n’est connu, le score est absent. Les revenus de référence du profil n’interviennent jamais à la place de revenus réels.

Les scores des mois passés sont recalculés à la fin du mois concerné, en ignorant les transactions et réservations postérieures. Ils changent si l’utilisateur corrige rétroactivement son historique. Le poids disponible peut différer entre périodes.

## Prévisions

Minimum 3, maximum 6 mois complets consécutifs, hors mois actif. À partir de la première dépense observée dans la série, les mois sans achat valent zéro. Les poids vont de 1 à N. Le résultat est arrondi dans l’unité entière de stockage. Une catégorie commence son propre historique à sa première dépense.

Avec 6 mois, `MAE_variation = Σ|dépenses_i − dépenses_(i−1)| / (N−1)` est affichée comme variation descriptive. Ce n’est ni une probabilité ni un intervalle de confiance du forecast. L’application n’affirme pas avoir entraîné un réseau neuronal. Une future implémentation ML pourra remplacer le moteur sans modifier le dépôt.

## Anomalies

- Montant : 5 achats antérieurs minimum dans la même catégorie, fenêtre de 180 jours, seuil `médiane + max(3 × 1,4826 × MAD, 1,5 × médiane)`. Les événements de montant portent sur les 31 derniers jours.
- Doublon possible : même montant, catégorie et commerçant, moins de 10 minutes, seconde opération strictement postérieure.
- Fréquence : au moins 14 jours d’historique ; seuil quotidien `max(6, ceil(3 × médiane des nombres d’opérations des jours précédents)))`, fenêtre maximale de 28 jours.
- Journée inhabituelle : au moins 14 jours d’historique et 7 journées d’achats antérieures ; total d’aujourd’hui supérieur à `max(3 × médiane, médiane + 3 × 1,4826 × MAD)`.

L’utilisateur peut confirmer la vérification d’une opération ou ignorer l’alerte. Ces décisions ne modifient aucune transaction.

## Simulation et coach

Le simulateur est une fonction pure. Trois soldes sont comparés : présent, après achat/revenu, puis après ce changement et réduction d’une fraction des dépenses restantes estimées. La fin de mois déduit les dépenses restantes et les achats déjà planifiés. Les futurs revenus inconnus ne sont pas ajoutés. L’absence de prévision demeure visible.

Le coach normalise les accents et reconnaît les intentions d’achat, prévision, économie, classement, dépense hebdomadaire/journalière, épargne et disponibilité. Il consulte `Ledger` à chaque question. Les messages ne sont pas envoyés à un serveur et ne sont pas conservés comme historique permanent.

## Sécurité et plateformes

La dérivation du PIN utilise PBKDF2-HMAC-SHA256, 120 000 itérations, sel aléatoire de 32 octets, sortie de 256 bits. Un seul enregistrement sécurisé contient sel et dérivé pour éviter un changement partiel de PIN. Après 5 erreurs, un délai d’une minute est conservé dans le coffre. Une comparaison accumule les différences d’octets. Le PIN ne chiffre pas la base.

Le verrouillage dispose d’un Navigator propre pour que formulaires, menus et boîtes de dialogue d’onboarding fonctionnent avant l’accès aux routes métier. L’application se verrouille au démarrage et au retour après 30 secondes d’arrière-plan si un PIN est défini. La biométrie utilise les API natives ; un PIN reste disponible.

Android utilise `FlutterFragmentActivity`, le thème AppCompat, minSdk 24, les permissions biométrie/notifications et des récepteurs de programmation. iOS contient les descriptions caméra, photos et Face ID, avec une cible iOS 15. La compilation et l’exécution iOS exigent macOS/Xcode et ne sont pas validées ici.

Les rappels programmés utilisent l’instant UTC correspondant à 9 h locale lors de la programmation. Une réouverture resynchronise les échéances ; un changement de fuseau sans réouverture peut décaler l’heure locale. Le système Android peut différer une notification approximative. Les contrôles métier sont exécutés au premier plan.
