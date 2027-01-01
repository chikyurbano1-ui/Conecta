import 'package:flutter/material.dart';

import '../../data/account_service.dart';
import '../../data/directory.dart';
import '../../data/review_models.dart';
import '../../data/work_service.dart';
import '../account/account_screen.dart';
import 'chat_screen.dart';
import 'common.dart';
import 'photos_section.dart';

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
  late final Future<String?> _avatar = widget.accounts.work.avatarOf(widget.provider.id);
  late final Future<List<Photo>> _photos = widget.accounts.work.photosOf(widget.provider.id);
  late final Future<List<Review>> _reviews = widget.accounts.work.reviewsOf(widget.provider.id);

  Future<void> _report(Review review) async {
    if (!await _ensureSignedIn() || !mounted) return;
    final reason = await askText(context, '¿Por qué la reseña es falsa?');
    if (reason == null || !mounted) return;
    if (await guarded(context, () => widget.accounts.work.reportReview(review, reason)) &&
        mounted) {
      showMessage(context, 'Denuncia enviada.');
    }
  }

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
    final payment = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('¿Cómo vas a pagar?'),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text('Le pagas directo al profesional. La app no cobra.'),
          ),
          for (final MapEntry(key: id, value: name) in paymentNames.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, id),
              child: Text(name),
            ),
        ],
      ),
    );
    if (payment == null || !mounted) return;
    final when = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (await guarded(context, () => widget.accounts.work.book(service.id, when, note, payment)) &&
        mounted) {
      showMessage(context, 'Solicitud enviada. Queda pendiente.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.provider;
    // Nadie chatea ni se contrata a sí mismo.
    final mine = widget.accounts.signedIn && widget.accounts.work.myId == p.id;
    return Scaffold(
      appBar: AppBar(title: Text(p.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FutureBuilder<String?>(
            future: _avatar,
            builder: (context, s) => s.data == null
                ? const SizedBox.shrink()
                : Center(
                    child: CircleAvatar(radius: 48, backgroundImage: NetworkImage(s.data!)),
                  ),
          ),
          Text(p.headline, style: Theme.of(context).textTheme.titleLarge),
          for (final line in [p.comuna, p.address ?? '', p.bio])
            if (line.isNotEmpty) Text(line),
          const SizedBox(height: 12),
          if (mine)
            const Text('Este es tu perfil: así lo ven los clientes. '
                'Agrega servicios en Mi cuenta para que puedan contratarte.')
          else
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
                      trailing: mine
                          ? null
                          : FilledButton(
                              onPressed: () => _book(s),
                              child: const Text('Contratar'),
                            ),
                    ),
                  ),
              ]);
            },
          ),
          FutureBuilder<List<Photo>>(
            future: _photos,
            builder: (context, s) => (s.data ?? const []).isEmpty
                ? const SizedBox.shrink()
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const SizedBox(height: 20),
                    Text('Trabajos', style: Theme.of(context).textTheme.titleMedium),
                    PhotoGrid(photos: s.data!),
                  ]),
          ),
          const SizedBox(height: 20),
          Text('Reseñas', style: Theme.of(context).textTheme.titleMedium),
          FutureBuilder<List<Review>>(
            future: _reviews,
            builder: (context, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (s.hasError) return const Text('No se pudieron cargar las reseñas.');
              final reviews = s.data!;
              if (reviews.isEmpty) return const Text('Todavía no tiene reseñas.');
              final average =
                  reviews.fold<int>(0, (sum, r) => sum + r.rating) / reviews.length;
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('${stars(average)} ${average.toStringAsFixed(1)} (${reviews.length})'),
                for (final r in reviews)
                  Card(
                    child: ListTile(
                      title: Text('${stars(r.rating)} ${r.author}'),
                      subtitle: r.comment.isEmpty ? null : Text(r.comment),
                      trailing: IconButton(
                        tooltip: 'Denunciar reseña',
                        icon: const Icon(Icons.flag_outlined),
                        onPressed: () => _report(r),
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
