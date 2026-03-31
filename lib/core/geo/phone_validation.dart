import 'african_countries.dart';
import 'country.dart';

class PhoneValidationResult {
  const PhoneValidationResult({
    required this.isValid,
    this.error,
  });

  final bool isValid;
  final String? error;
}

class PhoneValidation {
  static String digitsOnly(String raw) => raw.replaceAll(RegExp(r'\D'), '');

  static PhoneValidationResult validateNational({
    required Country country,
    required String nationalNumberRaw,
    String? requiredError,
    String? invalidError,
  }) {
    final national = digitsOnly(nationalNumberRaw);
    if (national.isEmpty) {
      return PhoneValidationResult(
        isValid: false,
        error: requiredError ?? 'Champ requis',
      );
    }
    if (country.phoneLength > 0 && national.length != country.phoneLength) {
      return PhoneValidationResult(
        isValid: false,
        error: invalidError ?? 'Numéro invalide',
      );
    }
    final re = RegExp(country.phoneRegex);
    if (!re.hasMatch(national)) {
      return PhoneValidationResult(
        isValid: false,
        error: invalidError ?? 'Numéro invalide',
      );
    }
    return const PhoneValidationResult(isValid: true);
  }

  static String toE164({
    required Country country,
    required String nationalNumberRaw,
  }) {
    final national = digitsOnly(nationalNumberRaw);
    final dial = country.dialCode.startsWith('+') ? country.dialCode : '+${country.dialCode}';
    return '$dial$national';
  }

  static ({Country? country, String national}) tryParseE164(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) return (country: null, national: '');

    var v = clean.replaceAll(' ', '');
    if (v.startsWith('00')) v = '+${v.substring(2)}';

    if (!v.startsWith('+')) {
      return (country: null, national: digitsOnly(v));
    }

    final digits = v.substring(1);
    if (digits.isEmpty) return (country: null, national: '');

    // Prefer longest dialCode match.
    Country? best;
    for (final c in AfricanCountries.all) {
      final dc = c.dialCode.startsWith('+') ? c.dialCode.substring(1) : c.dialCode;
      if (digits.startsWith(dc)) {
        if (best == null) {
          best = c;
        } else {
          final bestDc = best.dialCode.startsWith('+') ? best.dialCode.substring(1) : best.dialCode;
          if (dc.length > bestDc.length) best = c;
        }
      }
    }

    if (best == null) {
      return (country: null, national: digitsOnly(digits));
    }
    final dcDigits = best.dialCode.startsWith('+') ? best.dialCode.substring(1) : best.dialCode;
    final national = digitsOnly(digits.substring(dcDigits.length));
    return (country: best, national: national);
  }
}

