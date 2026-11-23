import '../core/money.dart';

class Category {
  const Category(this.id, this.name, this.icon, this.color);
  final String id, name, icon;
  final int color;
  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'color': color,
  };
  factory Category.fromJson(Map<String, dynamic> j) => Category(
    j['id'] as String,
    j['name'] as String,
    j['icon'] as String,
    j['color'] as int,
  );
}

const defaultCategories = [
  Category('food', 'Alimentation', 'restaurant', 0xFFFFB86B),
  Category('transport', 'Transport', 'train', 0xFF72B8FF),
  Category('shopping', 'Shopping', 'bag', 0xFFD29BFF),
  Category('health', 'Santé', 'health', 0xFFFF88A6),
  Category('education', 'Études', 'school', 0xFF8CDDC6),
  Category('home', 'Logement', 'home', 0xFFA79BFF),
  Category('bills', 'Factures', 'bolt', 0xFFFFDC85),
  Category('leisure', 'Loisirs', 'game', 0xFF96A4FF),
  Category('subscriptions', 'Abonnements', 'repeat', 0xFFF19BE4),
  Category('other', 'Autres', 'more', 0xFF9FABC3),
];

class Entry {
  const Entry({
    required this.id,
    required this.amount,
    required this.kind,
    required this.categoryId,
    required this.date,
    required this.description,
    this.payment = 'Carte',
    this.merchant = '',
    this.receipt,
    this.recurring = false,
    this.planned = false,
    this.occurrence,
  });
  final String id, kind, categoryId, description, payment, merchant;
  final int amount;
  final DateTime date;
  final String? receipt, occurrence;
  final bool recurring, planned;
  bool get isExpense => kind == 'expense';
  Map<String, Object?> toJson() => {
    'id': id,
    'amount': amount,
    'kind': kind,
    'category_id': categoryId,
    'date': date.toIso8601String(),
    'description': description,
    'payment': payment,
    'merchant': merchant,
    'receipt': receipt,
    'recurring': recurring ? 1 : 0,
    'planned': planned ? 1 : 0,
    'occurrence': occurrence,
  };
  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
    id: j['id'] as String,
    amount: j['amount'] as int,
    kind: j['kind'] as String,
    categoryId: j['category_id'] as String,
    date: DateTime.parse(j['date'] as String),
    description: j['description'] as String,
    payment: j['payment'] as String,
    merchant: j['merchant'] as String,
    receipt: j['receipt'] as String?,
    recurring: j['recurring'] == 1,
    planned: j['planned'] == 1,
    occurrence: j['occurrence'] as String?,
  );
}

class Budget {
  const Budget(
    this.id,
    this.categoryId,
    this.month,
    this.limit, {
    this.threshold = 70,
  });
  final String id, categoryId, month;
  final int limit, threshold;
  Map<String, Object?> toJson() => {
    'id': id,
    'category_id': categoryId,
    'month': month,
    'limit_amount': limit,
    'threshold': threshold,
  };
  factory Budget.fromJson(Map<String, dynamic> j) => Budget(
    j['id'] as String,
    j['category_id'] as String,
    j['month'] as String,
    j['limit_amount'] as int,
    threshold: j['threshold'] as int,
  );
}

class SavingsGoal {
  const SavingsGoal(this.id, this.name, this.target, this.date);
  final String id, name;
  final int target;
  final DateTime date;
  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'target': target,
    'date': date.toIso8601String(),
  };
  factory SavingsGoal.fromJson(Map<String, dynamic> j) => SavingsGoal(
    j['id'] as String,
    j['name'] as String,
    j['target'] as int,
    DateTime.parse(j['date'] as String),
  );
  int monthlySuggested(int saved, DateTime now) {
    final months = ((date.year - now.year) * 12 + date.month - now.month).clamp(
      1,
      1200,
    );
    return ((target - saved).clamp(0, target) + months - 1) ~/ months;
  }
}

class Contribution {
  const Contribution(this.id, this.goalId, this.amount, this.date);
  final String id, goalId;
  final int amount;
  final DateTime date;
  Map<String, Object?> toJson() => {
    'id': id,
    'goal_id': goalId,
    'amount': amount,
    'date': date.toIso8601String(),
  };
  factory Contribution.fromJson(Map<String, dynamic> j) => Contribution(
    j['id'] as String,
    j['goal_id'] as String,
    j['amount'] as int,
    DateTime.parse(j['date'] as String),
  );
}

class RecurringPayment {
  const RecurringPayment(
    this.id,
    this.name,
    this.categoryId,
    this.amount,
    this.nextDate,
    this.day,
  );
  final String id, name, categoryId;
  final int amount, day;
  final DateTime nextDate;
  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'category_id': categoryId,
    'amount': amount,
    'next_date': nextDate.toIso8601String(),
    'day': day,
  };
  factory RecurringPayment.fromJson(Map<String, dynamic> j) => RecurringPayment(
    j['id'] as String,
    j['name'] as String,
    j['category_id'] as String,
    j['amount'] as int,
    DateTime.parse(j['next_date'] as String),
    j['day'] as int,
  );
}

class AlertEvent {
  const AlertEvent(
    this.id,
    this.title,
    this.body,
    this.type,
    this.date, {
    this.status = 'new',
  });
  final String id, title, body, type, status;
  final DateTime date;
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'type': type,
    'date': date.toIso8601String(),
    'status': status,
  };
  factory AlertEvent.fromJson(Map<String, dynamic> j) => AlertEvent(
    j['id'] as String,
    j['title'] as String,
    j['body'] as String,
    j['type'] as String,
    DateTime.parse(j['date'] as String),
    status: j['status'] as String,
  );
}

class Profile {
  const Profile({
    this.name = '',
    this.income = 0,
    this.currency = 'TND',
    this.theme = 'dark',
    this.notifications = false,
    this.onboarded = false,
    this.demo = false,
    this.biometrics = false,
  });
  final String name, currency, theme;
  final int income;
  final bool notifications, onboarded, demo, biometrics;
  Profile copyWith({
    String? name,
    int? income,
    String? currency,
    String? theme,
    bool? notifications,
    bool? onboarded,
    bool? demo,
    bool? biometrics,
  }) => Profile(
    name: name ?? this.name,
    income: income ?? this.income,
    currency: currency ?? this.currency,
    theme: theme ?? this.theme,
    notifications: notifications ?? this.notifications,
    onboarded: onboarded ?? this.onboarded,
    demo: demo ?? this.demo,
    biometrics: biometrics ?? this.biometrics,
  );
  Map<String, Object?> toJson() => {
    'name': name,
    'income': income,
    'currency': currency,
    'theme': theme,
    'notifications': notifications,
    'onboarded': onboarded,
    'demo': demo,
    'biometrics': biometrics,
  };
  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    name: j['name'] as String,
    income: j['income'] as int,
    currency: j['currency'] as String,
    theme: j['theme'] as String,
    notifications: j['notifications'] as bool,
    onboarded: j['onboarded'] as bool,
    demo: j['demo'] as bool,
    biometrics: j['biometrics'] as bool,
  );
}

class Ledger {
  const Ledger({
    this.profile = const Profile(),
    this.categories = defaultCategories,
    this.entries = const [],
    this.budgets = const [],
    this.goals = const [],
    this.contributions = const [],
    this.recurring = const [],
    this.alerts = const [],
  });
  final Profile profile;
  final List<Category> categories;
  final List<Entry> entries;
  final List<Budget> budgets;
  final List<SavingsGoal> goals;
  final List<Contribution> contributions;
  final List<RecurringPayment> recurring;
  final List<AlertEvent> alerts;
  Category category(String id) => categories.firstWhere(
    (c) => c.id == id,
    orElse: () => defaultCategories.last,
  );
  List<Entry> actual(DateTime now) =>
      entries.where((t) => !t.planned && !t.date.isAfter(now)).toList();
  int saved(String id) => contributions
      .where((c) => c.goalId == id)
      .fold(0, (sum, c) => sum + c.amount);
  int get reserved => contributions.fold(0, (sum, c) => sum + c.amount);
  int balance(DateTime now) =>
      actual(now)
          .fold(0, (sum, t) => sum + (t.isExpense ? -t.amount : t.amount));
  int reservedAt(DateTime now) => contributions
      .where((c) => !c.date.isAfter(now))
      .fold(0, (sum, c) => sum + c.amount);
  int available(DateTime now) => balance(now) - reservedAt(now);
  int sum(
    DateTime month,
    DateTime now, {
    bool expense = true,
    String? category,
  }) => actual(now)
      .where(
        (t) =>
            inMonth(t.date, month) &&
            t.isExpense == expense &&
            (category == null || t.categoryId == category),
      )
      .fold(0, (sum, t) => sum + t.amount);
  String money(int amount, {bool compact = false}) =>
      Money.format(amount, currency: profile.currency, compact: compact);
}
