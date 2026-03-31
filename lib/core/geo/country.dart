class Country {
  const Country({
    required this.name,
    required this.nameEn,
    required this.code,
    required this.dialCode,
    required this.flag,
    required this.phoneRegex,
    required this.phoneLength,
  });

  final String name;
  final String nameEn;
  final String code; // ISO 3166-1 alpha-2
  final String dialCode; // ex: "+237"
  final String flag; // emoji
  final String phoneRegex; // regex de validation (numéro national, sans indicatif)
  final int phoneLength; // longueur attendue (0 = variable, regex fait foi)
}

