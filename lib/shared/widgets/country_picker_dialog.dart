import 'package:flutter/material.dart';

import '../../core/geo/african_countries.dart';
import '../../core/geo/country.dart';

Future<Country?> showAfricanCountryPickerDialog({
  required BuildContext context,
  required Country? selected,
  required bool useEnglishLabels,
}) {
  final pinned = <Country>[];
  final rest = <Country>[];

  for (final c in AfricanCountries.all) {
    if (AfricanCountries.pinnedCodes.contains(c.code)) {
      pinned.add(c);
    } else {
      rest.add(c);
    }
  }

  rest.sort((a, b) {
    final an = useEnglishLabels ? a.nameEn : a.name;
    final bn = useEnglishLabels ? b.nameEn : b.name;
    return an.toLowerCase().compareTo(bn.toLowerCase());
  });

  final countries = [...pinned, ...rest];

  return showDialog<Country>(
    context: context,
    builder: (ctx) {
      var query = '';
      return StatefulBuilder(
        builder: (ctx, setState) {
          final q = query.trim().toLowerCase();
          final filtered = q.isEmpty
              ? countries
              : countries.where((c) {
                  final name = (useEnglishLabels ? c.nameEn : c.name).toLowerCase();
                  return name.contains(q) ||
                      c.code.toLowerCase().contains(q) ||
                      c.dialCode.contains(q);
                }).toList();

          return AlertDialog(
            title: const Text('Choisir un pays'),
            content: SizedBox(
              width: 520,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search_rounded),
                      hintText: 'Rechercher (nom, code, indicatif)...',
                    ),
                    onChanged: (v) => setState(() => query = v),
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (ctx, index) {
                        final c = filtered[index];
                        final label = useEnglishLabels ? c.nameEn : c.name;
                        final isSelected = selected?.code == c.code;
                        return ListTile(
                          dense: true,
                          leading: Tooltip(
                            message: label,
                            child: Text(
                              c.flag,
                              style: const TextStyle(fontSize: 18),
                            ),
                          ),
                          title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${c.dialCode} • ${c.code}'),
                          trailing: isSelected ? const Icon(Icons.check_rounded) : null,
                          onTap: () => Navigator.of(ctx).pop(c),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Annuler'),
              ),
            ],
          );
        },
      );
    },
  );
}

