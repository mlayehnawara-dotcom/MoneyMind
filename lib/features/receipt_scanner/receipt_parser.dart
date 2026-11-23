import '../../core/money.dart';

class ReceiptDraft {
  const ReceiptDraft(this.text, this.amount, this.merchant, this.categoryId);
  final String text, merchant, categoryId;
  final int? amount;
}

abstract final class ReceiptParser {
  static ReceiptDraft parse(String text, {String currency = 'TND'}) {
    final lines = text
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    int? amount;
    for (final line in lines) {
      final normalized = line.toLowerCase().replaceAll('à', 'a');
      if (!RegExp(r'\btotal\b|net\s+a\s+payer|montant\s+a\s+payer')
              .hasMatch(normalized) ||
          RegExp(r'sous.?total|subtotal|total\s+ht|tva').hasMatch(normalized)) {
        continue;
      }
      final candidates = RegExp(r'\d+(?:[.,]\d{1,3})?').allMatches(line);
      for (final match in candidates) {
        try {
          amount = Money.parse(match.group(0)!, currency: currency);
        } on FormatException {
          /* Keep only valid, positive candidates. */
        }
      }
    }
    final merchant =
        lines
            .where((l) => RegExp(r'[a-zA-ZÀ-ÿ]{3,}').hasMatch(l))
            .firstOrNull ??
        '';
    final lower = text.toLowerCase();
    final category = RegExp('pharmacie|clinique|docteur').hasMatch(lower)
        ? 'health'
        : RegExp('taxi|station|essence|transport').hasMatch(lower)
        ? 'transport'
        : RegExp(
            'restaurant|carrefour|monoprix|cafe|café|market|marché|alimentation',
          ).hasMatch(lower)
        ? 'food'
        : 'other';
    return ReceiptDraft(
      text,
      amount,
      merchant.length > 120 ? merchant.substring(0, 120) : merchant,
      category,
    );
  }
}
