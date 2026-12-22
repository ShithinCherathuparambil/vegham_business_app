import '../formatters/money_formatter.dart';

/// Pure Dart input validators for registration, auth, and product forms.
abstract final class AppValidators {
  static String? requiredField(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email address is required';
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(v)) return 'Enter a valid email address';
    return null;
  }

  static String? mobile(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Mobile number is required';
    var digits = v.replaceAll(RegExp(r'[\s\-]'), '');
    if (digits.startsWith('+91')) {
      digits = digits.substring(3);
    } else if (digits.startsWith('91') && digits.length == 12) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0') && digits.length == 11) {
      digits = digits.substring(1);
    }
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
      return 'Enter a valid 10-digit Indian mobile number';
    }
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password is required';
    if (v.length < 8) return 'Password must be at least 8 characters';
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) return 'Confirm your password';
    if (value != password) return 'Passwords do not match';
    return null;
  }

  static String? sellingPrice(String? value) {
    final paise = MoneyFormatter.parseRupeesToPaise(value ?? '');
    if (paise == null || paise <= 0) {
      return 'Enter a valid positive selling price';
    }
    return null;
  }

  static String? offerPrice(String? value, String sellingPriceText) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final offer = MoneyFormatter.parseRupeesToPaise(trimmed);
    if (offer == null || offer < 0) {
      return 'Enter a valid non-negative offer price';
    }
    final selling = MoneyFormatter.parseRupeesToPaise(sellingPriceText);
    if (selling != null && offer > selling) {
      return 'Offer price cannot exceed selling price';
    }
    return null;
  }

  static String? quantity(String? value, {required String unit}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Available quantity is required';
    if (unit.toLowerCase() == 'piece') {
      final intVal = int.tryParse(v);
      if (intVal == null || intVal < 0) {
        return 'Piece quantity must be a whole non-negative number';
      }
      return null;
    }
    final match = RegExp(r'^\d+(?:\.\d{1,3})?$').hasMatch(v);
    if (!match) {
      return 'Enter a non-negative quantity (up to 3 decimals)';
    }
    return null;
  }
}
