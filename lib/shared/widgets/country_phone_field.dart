import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/geo/country.dart';
import '../../core/geo/phone_validation.dart';
import '../../l10n/app_localizations.dart';
import 'app_text_field.dart';

class CountryPhoneField extends StatelessWidget {
  const CountryPhoneField({
    super.key,
    required this.country,
    required this.onPickCountry,
    required this.controller,
    required this.decoration,
    required this.enabled,
    required this.requiredField,
    this.onValidityChanged,
  });

  final Country country;
  final VoidCallback onPickCountry;
  final TextEditingController controller; // national number only
  final InputDecoration decoration;
  final bool enabled;
  final String requiredField;
  final void Function(bool isValid)? onValidityChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final maxLen = country.phoneLength > 0 ? country.phoneLength : null;
    final formatters = <TextInputFormatter>[
      FilteringTextInputFormatter.digitsOnly,
      if (maxLen != null) LengthLimitingTextInputFormatter(maxLen),
    ];

    return AppTextField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.phone,
      inputFormatters: formatters,
      decoration: decoration.copyWith(
        prefixIcon: _CountryPrefixButton(
          flag: country.flag,
          dialCode: country.dialCode,
          countryName: Localizations.localeOf(context).languageCode == 'en'
              ? country.nameEn
              : country.name,
          enabled: enabled,
          onTap: enabled ? onPickCountry : null,
        ),
      ),
      validator: (raw) {
        final res = PhoneValidation.validateNational(
          country: country,
          nationalNumberRaw: raw ?? '',
          requiredError: requiredField,
          invalidError: l10n.invalidNumber,
        );
        onValidityChanged?.call(res.isValid);
        return res.error;
      },
      onChanged: (v) {
        final res = PhoneValidation.validateNational(
          country: country,
          nationalNumberRaw: v,
          requiredError: requiredField,
          invalidError: l10n.invalidNumber,
        );
        onValidityChanged?.call(res.isValid);
      },
    );
  }
}

class _CountryPrefixButton extends StatelessWidget {
  const _CountryPrefixButton({
    required this.flag,
    required this.dialCode,
    required this.countryName,
    required this.enabled,
    required this.onTap,
  });

  final String flag;
  final String dialCode;
  final String countryName;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: countryName,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 92),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(flag, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    dialCode,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: enabled
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_drop_down_rounded,
                  size: 18,
                  color: enabled
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

