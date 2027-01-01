import 'package:flutter/material.dart';

import '../../data/account_service.dart';
import '../../data/directory.dart';
import '../../data/work_service.dart';
import '../account/account_screen.dart';
import 'chat_screen.dart';
import 'common.dart';

/// Ficha de un profesional verificado: servicios, chat y contratación.
class ProviderScreen extends StatefulWidget {
  const ProviderScreen({super.key, required this.accounts, required this.provider});

  final AccountService accounts;
  final Provider provider;

  @override
  State<ProviderScreen> createState() => _ProviderScreenState();
}

class _ProviderScreenState extends State<ProviderScreen> {
  late Future<List<ServiceItem>> _services =
      widget.accounts.work.servicesOf(widget.provider.id);

  Future<bool> _ensureSignedIn() async {
    if (widget.accounts.signedIn) return true;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AccountScreen(accounts: widget.accounts),
    ));
    return widget.accounts.signedIn;
  }

  Future<void> _chat() async {
    if (!await _ensureSignedIn() || !mounted) return;
    await openChat(context, widget.accounts.work, widget.provider.id, widget.provider.name);
  }

  Future<void> _book(ServiceItem service) async {
    if (!await _ensureSignedIn() || !mounted) return;
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
      initialDate: now.add(const Duration(days: 1)),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 10, minute: 0));
    if (time == null || !mounted) return;
    final note = await askText(context, '¿Algo que deba saber?');
    if (note == null || !mounted) return;
    final when = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (await guarded(context, () => widget.accounts.work.book(service.id, when, note)) &&
        mounted) {
      showMessage(context, 'Solicitud enviada. Queda pendiente.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;
    return Scaffold(
      appBar: AppBar(title: Text(p.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(p.headline, style: Theme.of(context).textTheme.titleLarge),
          for (final line in [p.comuna, p.address ?? '', p.bio])
            if (line.isNotEmpty) Text(line),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: _chat,
            icon: const Icon(Icons.chat_bubble_outline),
            label: const Text('Chatear'),
          ),
          const SizedBox(height: 20),
          Text('Servicios', style: Theme.of(context).textTheme.titleMedium),
          FutureBuilder<List<ServiceItem>>(
            future: _services,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return TextButton(
                  onPressed: () => setState(() {
                    _services = widget.accounts.work.servicesOf(p.id);
                  }),
                  child: const Text('Reintentar'),
                );
              }
              final services = snapshot.data!;
              if (services.isEmpty) return const Text('Todavía no publica servicios.');
              return Column(children: [
                for (final s in services)
                  Card(
                    child: ListTile(
                      title: Text(s.title),
                      subtitle: Text(s.price == null ? 'A cotizar' : money(s.price!)),
                      trailing: FilledButton(
                        onPressed: () => _book(s),
                        child: const Text('Contratar'),
                      ),
                    ),
                  ),
              ]);
            },
          ),
          const SizedBox(height: 12),
          const Text('Por ahora el pago se acuerda directamente con el profesional.'),
        ],
      ),
    );
  }
}
