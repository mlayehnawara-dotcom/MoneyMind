import '../../core/money.dart';
import '../../data/models.dart';
import '../../intelligence/forecasting/forecaster.dart';
import '../../intelligence/simulation.dart';

class CoachReply {
  const CoachReply(this.text, {this.path, this.action});
  final String text;
  final String? path, action;
}

abstract final class CoachEngine {
  static CoachReply answer(String question, Ledger ledger, DateTime now) {
    var q = question.toLowerCase();
    const accents = {
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'à': 'a',
      'â': 'a',
      'î': 'i',
      'ô': 'o',
      'ù': 'u',
      'û': 'u',
      'ç': 'c',
      '’': "'",
    };
    for (final entry in accents.entries) {
      q = q.replaceAll(entry.key, entry.value);
    }
    final match = RegExp(r'(\d[\d ]*(?:[.,]\d{1,3})?)').firstMatch(q);
    int? requested;
    if (match != null) {
      try {
        requested = Money.parse(
          match.group(1)!.replaceAll(' ', ''),
          currency: ledger.profile.currency,
        );
      } on FormatException {
        /* Ask for an explicit valid amount below. */
      }
    }
    if (q.contains('acheter') ||
        q.contains('achat') ||
        q.contains('puis-je') ||
        q.contains('ordinateur') ||
        q.contains('telephone')) {
      if (requested == null) {
        return const CoachReply(
          'Quel montant souhaitez-vous tester ? Par exemple : « Puis-je acheter un ordinateur à 2 000 DT ? »',
        );
      }
      final result = Simulator.run(ledger, now, requested);
      return CoachReply(
        'Après un achat de ${ledger.money(requested)}, votre solde serait de ${ledger.money(result.purchase)}. '
        'Risque selon votre solde disponible : ${result.risk.toLowerCase()}. '
        '${result.goalShortfall > 0 ? 'Il manquerait ${ledger.money(result.goalShortfall)} pour préserver toutes vos réservations.' : 'Vos réservations actuelles resteraient couvertes.'} '
        'Cette simulation n’enregistre aucune opération.',
        path: '/simulator',
        action: 'Comparer les scénarios',
      );
    }
    if (q.contains('previ') ||
        q.contains('prochain mois') ||
        q.contains('mois prochain')) {
      final forecast = Forecaster.predict(ledger, now);
      return CoachReply(
        forecast.estimate == null
            ? 'Je ne peux pas encore prévoir vos dépenses : au moins 3 mois complets sont nécessaires.'
            : 'Vos dépenses du mois prochain sont estimées à ${ledger.money(forecast.estimate!)} par moyenne mobile pondérée sur ${forecast.values.length} mois complets. Ce montant reste une estimation.',
        path: '/analytics',
        action: 'Voir la méthode',
      );
    }
    if (q.contains('econom') || q.contains('reduire')) {
      final discretionary =
          ledger.categories
              .where(
                (c) => [
                  'leisure',
                  'shopping',
                  'subscriptions',
                  'food',
                ].contains(c.id),
              )
              .map((c) => (c.name, ledger.sum(now, now, category: c.id)))
              .toList()
            ..sort((a, b) => b.$2.compareTo(a.$2));
      final total = discretionary.fold(0, (s, c) => s + c.$2);
      if (total == 0) {
        return const CoachReply(
          'Je n’ai pas encore de dépenses à analyser dans les catégories alimentation, loisirs, shopping et abonnements. Enregistrez vos achats pour recevoir une suggestion calculée.',
        );
      }
      if (requested != null && requested > total) {
        return CoachReply(
          'Votre objectif de ${ledger.money(requested)} dépasse les ${ledger.money(total)} enregistrés ce mois-ci dans les postes ajustables. Je ne peux pas justifier cette économie à partir des données disponibles.',
        );
      }
      final target = requested ?? total ~/ 10;
      return CoachReply(
        'Économiser ${ledger.money(target)} correspond à une réduction d’environ ${(target * 100 / total).ceil()} % des ${ledger.money(total)} déjà dépensés ce mois dans les postes ajustables. '
        'Le plus important est ${discretionary.first.$1} (${ledger.money(discretionary.first.$2)}). Cette piste est un scénario pour un mois comparable, pas une économie garantie.',
        path: '/budgets',
        action: 'Ajuster mes budgets',
      );
    }
    if (q.contains('categorie') ||
        q.contains('plus depense') ||
        q.contains('consomme')) {
      final amounts =
          ledger.categories
              .map((c) => (c, ledger.sum(now, now, category: c.id)))
              .toList()
            ..sort((a, b) => b.$2.compareTo(a.$2));
      if (amounts.isEmpty || amounts.first.$2 == 0) {
        return const CoachReply(
          'Aucune dépense comptabilisée ce mois-ci. Les opérations planifiées restent exclues.',
        );
      }
      return CoachReply(
        '${amounts.first.$1.name} est votre première catégorie ce mois-ci avec ${ledger.money(amounts.first.$2)}.',
        path: '/analytics',
        action: 'Explorer la répartition',
      );
    }
    if (q.contains('semaine') ||
        q.contains('depens') ||
        q.contains('aujourd')) {
      final start = q.contains('semaine')
          ? DateTime(
              now.year,
              now.month,
              now.day,
            ).subtract(Duration(days: now.weekday - 1))
          : q.contains('aujourd')
          ? DateTime(now.year, now.month, now.day)
          : monthStart(now);
      final list = ledger
          .actual(now)
          .where((t) => t.isExpense && !t.date.isBefore(start))
          .toList();
      return CoachReply(
        'Vous avez dépensé ${ledger.money(list.fold(0, (s, t) => s + t.amount))} '
        '${q.contains('semaine')
            ? 'depuis lundi'
            : q.contains('aujourd')
            ? 'aujourd’hui'
            : 'ce mois-ci'}, '
        'sur ${list.length} opération${list.length > 1 ? 's' : ''} comptabilisée${list.length > 1 ? 's' : ''}.',
        path: '/transactions',
        action: 'Voir les opérations',
      );
    }
    if (q.contains('epargne') || q.contains('objectif')) {
      return CoachReply(
        'Vous avez réservé ${ledger.money(ledger.reserved)} pour ${ledger.goals.length} objectif(s). '
        'Votre épargne nette du mois (revenus moins dépenses) est de ${ledger.money(ledger.sum(now, now, expense: false) - ledger.sum(now, now))}. '
        'Une réservation n’est pas une dépense.',
        path: '/savings',
        action: 'Suivre mes projets',
      );
    }
    if (q.contains('budget') ||
        q.contains('solde') ||
        q.contains('disponible') ||
        q.contains('reste')) {
      return CoachReply(
        'Votre solde comptabilisé est de ${ledger.money(ledger.balance(now))}. '
        'Après les réservations d’objectifs, ${ledger.money(ledger.available(now))} restent disponibles. '
        'Le revenu mensuel de référence du profil n’est pas ajouté automatiquement au solde.',
        path: '/budgets',
        action: 'Voir mes budgets',
      );
    }
    return const CoachReply(
      'Je suis votre assistant local à intentions, sans modèle de langage ni connexion cloud. '
      'Je peux calculer vos dépenses de la semaine, votre catégorie principale, votre solde disponible, vos prévisions et l’effet d’un achat. Essayez une des suggestions ci-dessous.',
    );
  }
}
