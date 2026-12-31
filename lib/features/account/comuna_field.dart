import 'package:flutter/material.dart';

import '../../data/account_service.dart';

class ComunaField extends StatelessWidget {
  const ComunaField({super.key, required this.comunas, this.value, required this.onChanged});

  final List<Comuna> comunas;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<int>(
        initialValue: value,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Comuna'),
        items: [
          for (final c in comunas) DropdownMenuItem(value: c.id, child: Text(c.name)),
        ],
        onChanged: onChanged,
        validator: (v) => v == null ? 'Elige tu comuna' : null,
      );
}
