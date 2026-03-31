class PasswordPolicyResult {
  const PasswordPolicyResult({required this.ok, this.error});
  final bool ok;
  final String? error;
}

class PasswordPolicy {
  static const int minLength = 8;

  static PasswordPolicyResult validate(String raw) {
    final v = raw.trim();
    if (v.length < minLength) {
      return const PasswordPolicyResult(ok: false, error: 'min_length');
    }
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(v);
    final hasDigit = RegExp(r'\d').hasMatch(v);
    if (!hasLetter || !hasDigit) {
      return const PasswordPolicyResult(ok: false, error: 'needs_letter_digit');
    }
    return const PasswordPolicyResult(ok: true);
  }
}

