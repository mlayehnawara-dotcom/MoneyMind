# Scénario de soutenance — 7 minutes

## Préparation

Installer et lancer MoneyMind sur un appareil Android validé. Au premier lancement, parcourir les quatre écrans puis créer « Amira » avec le mode de démonstration activé. Utiliser TND. Choisir éventuellement un PIN mémorisable uniquement pour la présentation. Le bandeau « MODE DÉMONSTRATION » doit rester visible.

Le jeu de données est généré autour de la date locale de lancement : six mois complets et le mois actif. Les valeurs affichées peuvent donc varier ; annoncer les valeurs visibles, jamais un chiffre figé de cette fiche.

## 0:00–1:00 — Une vue d’ensemble

« MoneyMind est un compagnon financier local : les chiffres restent sur l’appareil. Ce bandeau indique que nous regardons des données fictives. »

Montrer le solde, le disponible hors objectifs, les dépenses du mois et le score. Ouvrir « Comprendre mon score » pour présenter les facteurs et leurs poids. Expliquer que les éléments sans données sont exclus du calcul.

## 1:00–2:00 — Une vraie écriture

Ajouter une dépense « Déjeuner campus », 12,500 DT, Alimentation, Espèces, date actuelle. Vérifier la modification immédiate du solde et du budget. Dans Transactions, rechercher « campus », modifier à 13,000 DT puis afficher le détail. Supprimer cette dépense en fin de démonstration pour illustrer le CRUD.

## 2:00–3:00 — Budgets et projets

Créer ou ajuster un budget « Alimentation » suffisamment bas pour que les dépenses existantes dépassent 70 %. Ouvrir les alertes et montrer les seuils calculés sans doublons lors d’un retour sur l’écran.

Ouvrir l’objectif « Mon prochain ordinateur ». Réserver 50,000 DT, puis retirer 10,000 DT. Montrer l’historique. « Le solde total est identique : je réserve de l’argent déjà disponible, je ne crée ni revenu ni dépense. »

## 3:00–4:00 — Intelligence explicable

Dans Analyses, sélectionner 3 puis 12 mois. Montrer le donut et les barres revenus/dépenses. Faire défiler vers la prévision : la courbe passée est réelle et la partie pointillée est une estimation. Ouvrir l’explication de la moyenne mobile pondérée.

« Il faut au moins trois mois complets. Un profil vide ne recevra pas de prévision inventée. L’incertitude affichée n’est pas une garantie statistique. »

## 4:00–5:00 — La signature MoneyMind

Ouvrir le simulateur. Tester un téléphone à 1 500 DT avec le curseur. Déplacer le curseur de réduction vers 20 %. Comparer les soldes et expliquer le risque calculé à partir du disponible et des réservations.

Vérifier que les transactions n’ont pas changé. Utiliser « Planifier cet achat », relire le formulaire puis confirmer le statut planifié. Dans Transactions → Planifiées, montrer que cette opération ne modifie pas le solde réel.

## 5:00–6:00 — Le coach et le reçu

Demander « Combien ai-je dépensé cette semaine ? », puis « Puis-je acheter un ordinateur à 2 000 DT ? ». Préciser qu’il s’agit d’un assistant local à intentions, sans LLM ni API simulée.

Si la caméra et l’OCR ont été validés sur cet appareil, scanner un reçu latin bien éclairé et corriger les champs avant confirmation. Sinon, montrer le parcours de saisie manuelle et annoncer explicitement que l’OCR natif n’a pas encore été validé sur ce poste. Ne pas présenter une extraction préparée comme un résultat de caméra en direct.

## 6:00–7:00 — Fiabilité et confidentialité

Dans Profil, passer au thème clair puis revenir au sombre. Exporter une sauvegarde JSON. Expliquer que les images et le PIN sont exclus, et que la base SQLite n’est pas chiffrée par le simple verrouillage de l’interface.

Présenter le rapport des tests exécutés et les diagrammes. Terminer en montrant la différence entre test de widget, persistance SQLite réelle et validation native sur téléphone. Les résultats disponibles sont consignés dans `VALIDATION.md`.

## Démontrer une anomalie de manière reproductible

Sur un registre de démonstration, saisir cinq petits achats de même catégorie à des dates antérieures, puis un achat nettement supérieur à une date ultérieure. Le seuil compare la transaction à ses achats précédents uniquement, avec au moins cinq observations. Ouvrir Alertes et choisir « J’ai vérifié cette dépense ». Une alerte est une invitation à vérifier, jamais une accusation de fraude.
