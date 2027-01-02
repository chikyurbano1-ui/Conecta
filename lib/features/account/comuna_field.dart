import 'package:flutter/material.dart';

import '../../data/account_service.dart';

/// Primero la región y después la comuna.
class ComunaField extends StatefulWidget {
  const ComunaField({super.key, required this.comunas, this.value, required this.onChanged});

  final List<Comuna> comunas;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  State<ComunaField> createState() => _ComunaFieldState();
}

class _ComunaFieldState extends State<ComunaField> {
  String? _region;

  @override
  Widget build(BuildContext context) {
    final regions = {for (final c in widget.comunas) c.region}.toList()..sort();
    final chosen = widget.comunas.where((c) => c.id == widget.value).firstOrNull;
    final region = chosen?.region ??
        _region ??
        (regions.length == 1 ? regions.first : null);
    return Column(
      spacing: 12,
      children: [
        DropdownButtonFormField<String>(
          initialValue: region,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Región'),
          items: [
            for (final r in regions)
              DropdownMenuItem(value: r, child: Text(r.isEmpty ? 'Santiago' : r)),
          ],
          onChanged: (r) {
            if (r == region) return;
            setState(() => _region = r);
            widget.onChanged(null);
          },
        ),
        DropdownButtonFormField<int>(
          key: ValueKey(region),
          initialValue: chosen?.id,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Comuna'),
          items: [
            for (final c in widget.comunas)
              if (c.region == region) DropdownMenuItem(value: c.id, child: Text(c.name)),
          ],
          onChanged: widget.onChanged,
          validator: (v) => v == null ? 'Elige tu comuna' : null,
        ),
      ],
    );
  }
}
