# Schéma de la base locale

Fichier : `moneymind.sqlite` dans le répertoire privé de support de l’application. Moteur : SQLite, accès Drift. Autorité du schéma : `lib/data/database/database.dart`, constante `schemaStatements`.

## Tables

| Table | Champs principaux | Contraintes |
| --- | --- | --- |
| `users` | `id`, `name`, `income`, `currency` | Un utilisateur `local`, revenu ≥ 0, devise TND/EUR/USD |
| `categories` | `id`, `name`, `icon`, `color` | Nom unique, 10 valeurs initiales, catégories personnelles possibles |
| `transactions` | `id`, `amount`, `kind`, `category_id`, `date`, `description`, `payment`, `merchant`, `receipt`, `recurring`, `planned`, `occurrence` | Montant > 0, maximum 10¹² millièmes, type income/expense, catégorie existante, description non vide, occurrence unique |
| `budgets` | `id`, `category_id`, `month`, `limit_amount`, `threshold` | Couple catégorie/mois unique, plafond > 0, seuil 1–100 |
| `savings_goals` | `id`, `name`, `target`, `date` | Cible > 0, nom non vide |
| `savings_contributions` | `id`, `goal_id`, `amount`, `date` | Montant signé non nul, objectif existant, cascade lors de sa suppression |
| `recurring_transactions` | `id`, `name`, `category_id`, `amount`, `next_date`, `day` | Charge mensuelle > 0, jour d’ancrage 1–31 |
| `anomaly_events` | `id`, `title`, `body`, `type`, `date`, `status` | Statut new/dismissed/confirmed ; table commune des alertes budget, objectif, récurrent et anomalie |
| `financial_insights` | `id`, `month`, `body`, `generated_at` | Dernières explications calculées, régénérables |
| `app_settings` | `key`, `value` | Clé unique ; profil de préférences sérialisé en JSON |

Les dates sont des chaînes ISO 8601, les mois des clés `AAAA-MM`, les booléens SQL des entiers contraints à 0/1. Le dépôt applique la validation des dates et devises. Les index `tx_date` et `tx_category_date` préparent les requêtes d’historique. Les clés étrangères sont activées avec `PRAGMA foreign_keys = ON`.

## Relations

```mermaid
erDiagram
  categories ||--o{ transactions : classe
  categories ||--o{ budgets : limite
  categories ||--o{ recurring_transactions : classe
  savings_goals ||--o{ savings_contributions : reserve
  users {
    string id PK
    string name
    int income
    string currency
  }
  transactions {
    string id PK
    int amount
    string category_id FK
    string kind
    string date
    bool planned
    string occurrence UK
  }
  budgets {
    string id PK
    string category_id FK
    string month
    int limit_amount
  }
  savings_goals {
    string id PK
    string name
    int target
    string date
  }
  savings_contributions {
    string id PK
    string goal_id FK
    int amount
    string date
  }
```

La base est mono-utilisateur ; les autres tables appartiennent implicitement au profil local. Les alertes et explications sont dérivées et utilisent des identifiants stables, sans lien FK strict vers une opération afin de conserver leur historique après correction du registre.

## Réservations sans double comptage

Le montant épargné d’un objectif n’est pas stocké en double dans `savings_goals`. Il est calculé par somme des contributions. Un dépôt est une contribution positive, un retrait négatif. L’ajout d’une contribution vérifie le disponible dans la même transaction SQLite. Supprimer l’objectif supprime ses contributions et libère les réservations, sans altérer le solde financier.

## Récurrences et fin de mois

Une charge récurrente est un modèle, pas une dépense automatiquement créée. Le règlement explicite enregistre une opération avec `occurrence = identifiantRègle:AAAA-MM`, puis avance l’échéance dans une transaction. Le jour d’ancrage est préservé : 31 janvier → 28 février → 31 mars. Un double règlement de la même occurrence est refusé.

## Migrations et sauvegardes

La version initiale est 1 ; `onCreate` exécute les instructions SQL. Une future version doit ajouter un `onUpgrade` explicite, conserver les données existantes et être testée sur une base de la version précédente. Aucune migration fictive n’est annoncée comme testée.

Le format JSON porte `version: 1` et `unit: currency/1000`. L’import valide le format et les identifiants avant remplacement ; toutes les écritures se trouvent dans une transaction unique. Les tables dérivées peuvent être régénérées. Le PIN est extérieur à SQLite et absent de l’export. Les images ne sont pas incorporées ; les chemins importés sont retirés. La devise du profil est restaurée avant les opérations.
