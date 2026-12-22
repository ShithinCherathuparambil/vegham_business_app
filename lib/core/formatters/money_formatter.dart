/// Exact INR / paise conversion without floating-point arithmetic.
abstract final class MoneyFormatter {
  /// Parses a decimal rupee string (e.g. "120.50") into integer paise (12050).
  /// Returns null if invalid or negative.
  static int? parseRupeesToPaise(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(trimmed);
    if (match == null) return null;
    final rupees = int.tryParse(match.group(1)!);
    if (rupees == null) return null;
    final paisePart = (match.group(2) ?? '').padRight(2, '0');
    final paise = int.tryParse(paisePart) ?? 0;
    return rupees * 100 + paise;
  }

  /// Formats integer paise into INR string (e.g. 12050 -> "₹120.50").
  static String formatPaise(int paise) {
    final negative = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ 100;
    final rem = absPaise % 100;
    final remStr = rem.toString().padLeft(2, '0');
    return '${negative ? '-' : ''}₹$rupees.$remStr';
  }
}
