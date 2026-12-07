import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_extensions.dart';
import '../../architect/models/architect_project_dossier.dart';

class BimProjectCreationDraft {
  BimProjectCreationDraft({String name = ''})
    : name = TextEditingController(text: name);

  final TextEditingController name;
  final settlement = TextEditingController();
  final client = TextEditingController();
  final year = TextEditingController(text: DateTime.now().year.toString());

  bool get isValid =>
      [
        name,
        settlement,
        client,
      ].every((field) => field.text.trim().isNotEmpty) &&
      validProjectYear(year.text);

  ArchitectProjectDossier get details => ArchitectProjectDossier(
    settlement: settlement.text.trim(),
    client: client.text.trim(),
    year: year.text.trim(),
  );

  void dispose() {
    for (final controller in [name, settlement, client, year]) {
      controller.dispose();
    }
  }
}

bool validProjectYear(String value) {
  final year = int.tryParse(value.trim());
  return year != null && year >= 1000 && year <= 9999;
}

class BimProjectCreationFields extends StatelessWidget {
  const BimProjectCreationFields({super.key, required this.draft});
  final BimProjectCreationDraft draft;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      children: [
        for (final field in [
          (draft.name, l.bimProjectName),
          (draft.settlement, l.projectRegistrySettlement),
          (draft.client, l.architectDossierClient),
          (draft.year, l.architectDossierYear),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextFormField(
              controller: field.$1,
              keyboardType: field.$1 == draft.year
                  ? TextInputType.number
                  : TextInputType.text,
              decoration: InputDecoration(
                labelText: field.$2,
                border: const OutlineInputBorder(),
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? l.projectRegistryRequired
                  : field.$1 == draft.year && !validProjectYear(value!)
                  ? l.projectRegistryInvalidYear
                  : null,
            ),
          ),
      ],
    );
  }
}
