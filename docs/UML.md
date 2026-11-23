# Diagrammes UML

## Classes principales

```mermaid
classDiagram
  class MoneyDatabase {
    +schemaVersion int
    +migration MigrationStrategy
    +open() MoneyDatabase
    +memory() MoneyDatabase
  }
  class LedgerRepository {
    +load() Future~Ledger~
    +saveEntry(Entry, DateTime)
    +deleteEntry(String)
    +saveBudget(Budget)
    +contribute(String, int, DateTime)
    +payRecurring(String, DateTime)
    +importJson(String, DateTime)
    +exportJson() Future~String~
  }
  class LedgerController {
    +build() Future~Ledger~
    +mutate(action)
    +reload()
  }
  class Ledger {
    +Profile profile
    +balance(DateTime) int
    +available(DateTime) int
    +sum(DateTime, DateTime) int
    +saved(String) int
  }
  class Entry {
    +String id
    +int amount
    +String kind
    +DateTime date
    +bool planned
    +bool recurring
  }
  class SavingsGoal {
    +String id
    +int target
    +DateTime date
    +monthlySuggested(int, DateTime) int
  }
  class Contribution {
    +String goalId
    +int amount
    +DateTime date
  }
  class Forecaster {
    +predict(Ledger, DateTime) Forecast
  }
  class HealthScore {
    +int? score
    +calculate(Ledger, DateTime) HealthScore
  }
  class AnomalyDetector {
    +detect(Ledger, DateTime) List~AlertEvent~
  }
  class Simulator {
    +run(Ledger, DateTime, int) Simulation
  }
  class CoachEngine {
    +answer(String, Ledger, DateTime) CoachReply
  }
  LedgerController --> LedgerRepository
  LedgerRepository --> MoneyDatabase
  LedgerController --> Ledger
  Ledger "1" o-- "*" Entry
  Ledger "1" o-- "*" SavingsGoal
  SavingsGoal "1" <-- "*" Contribution
  Forecaster ..> Ledger
  HealthScore ..> Ledger
  AnomalyDetector ..> Ledger
  Simulator ..> Forecaster
  CoachEngine ..> Simulator
```

## Cas d’utilisation

Mermaid ne propose pas de syntaxe UML use-case native : le diagramme suivant représente l’acteur, la frontière de l’application et les cas avec des nœuds arrondis.

```mermaid
flowchart LR
  U[Utilisateur local]
  subgraph MoneyMind[Application MoneyMind hors ligne]
    A([Créer son profil et choisir le mode démo])
    B([Se déverrouiller avec PIN ou biométrie])
    C([Gérer revenus et dépenses])
    D([Photographier et confirmer un reçu])
    E([Définir des budgets et traiter des alertes])
    F([Réserver ou retirer de l’épargne])
    G([Consulter analyses, prévisions et score])
    H([Simuler un achat ou un revenu])
    I([Planifier explicitement un achat])
    J([Questionner le coach local])
    K([Confirmer un paiement récurrent])
    L([Exporter ou restaurer une sauvegarde])
  end
  U --> A
  U --> B
  U --> C
  U --> D
  U --> E
  U --> F
  U --> G
  U --> H
  U --> J
  U --> K
  U --> L
  D -. champs à revoir .-> C
  H -. extension volontaire .-> I
  I -. exclue du solde réel .-> C
  J -. consulte .-> G
  K -. crée une occurrence .-> C
```

## Séquence d’une opération

```mermaid
sequenceDiagram
  actor U as Utilisateur
  participant V as Éditeur Flutter
  participant C as LedgerController
  participant R as LedgerRepository
  participant D as SQLite / Drift
  participant N as Notifications
  U->>V: Confirmer le formulaire
  V->>V: Valider montant, type, catégorie et date
  V->>C: mutate(saveEntry)
  C->>R: saveEntry
  R->>D: INSERT ou UPDATE paramétré
  D-->>R: Écriture confirmée
  C->>R: Recalculer alertes et charger Ledger
  R-->>C: Nouvel instantané
  C-->>V: État Riverpod actualisé
  C->>N: Publier les nouveaux événements si autorisés
  V-->>U: Fermer l’éditeur et actualiser les vues
```
