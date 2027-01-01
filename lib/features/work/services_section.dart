import 'package:flutter/material.dart';

import '../../data/work_service.dart';
import '../account/account_screen.dart';
import 'common.dart';

/// Servicios que publica la persona en su perfil.
class ServicesSection extends StatefulWidget {
  const ServicesSection({super.key, required this.work});
  final WorkService work;

  @override
  State<ServicesSection> createState() => _ServicesSectionState();
}

class _ServicesSectionState extends State<ServicesSection> {
  late Future<List<ServiceItem>> _services = widget.work.servicesOf(widget.work.myId);

  void _reload() => setState(() {
        _services = widget.work.servicesOf(widget.work.myId);
      });

  Future<void> _add() async {
    final title = await askText(context, 'Nombre del servicio');
    if (title == null || !mounted) return;
    if (title.length < 3) return showMessage(context, 'Mínimo 3 letras.');
    final text = await askText(context, 'Precio (vacío = a cotizar)',
        keyboard: TextInputType.number);
    if (text == null || !mounted) return;
    final price = text.isEmpty ? null : int.tryParse(text.replaceAll('.', ''));
    if (text.isNotEmpty && (price == null || price <= 0)) {
      return showMessage(context, 'Escribe solo números.');
    }
    if (await guarded(context, () => widget.work.addService(title, price)) && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Mis servicios', style: Theme.of(context).textTheme.titleMedium),
          const Text('Lo que ofreces y cuánto cobras, por ejemplo: '
              '«Corte de pelo, \$8.000». Los clientes lo ven en tu perfil.'),
          FutureBuilder<List<ServiceItem>>(
            future: _services,
            builder: (context, snapshot) => Column(children: [
              for (final s in snapshot.data ?? const <ServiceItem>[])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.title),
                  subtitle: Text(s.price == null ? 'A cotizar' : money(s.price!)),
                  trailing: IconButton(
                    tooltip: 'Quitar',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      await guarded(context, () => widget.work.removeService(s.id));
                      if (mounted) _reload();
                    },
                  ),
                ),
            ]),
          ),
          OutlinedButton(onPressed: _add, child: const Text('Agregar servicio')),
        ],
      );
}
