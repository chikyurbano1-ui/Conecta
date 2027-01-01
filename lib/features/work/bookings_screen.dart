import 'package:flutter/material.dart';

import '../../data/review_models.dart';
import '../../data/work_service.dart';
import '../account/account_screen.dart';
import 'chat_screen.dart';
import 'common.dart';

const _statusNames = {
  'pending': 'Pendiente',
  'accepted': 'Aceptado',
  'rejected': 'Rechazado',
  'in_progress': 'En curso',
  'completed': 'Completado',
  'cancelled': 'Cancelado',
};

String dateTimeText(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key, required this.work});
  final WorkService work;

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  Set<String> _reviewed = const {};
  late Future<List<Booking>> _bookings = _load();

  Future<List<Booking>> _load() async {
    final bookings = await widget.work.myBookings();
    _reviewed = await widget.work.reviewedBookings();
    return bookings;
  }

  void _reload() => setState(() {
        _bookings = _load();
      });

  Future<void> _rate(Booking b) async {
    final rating = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('¿Cómo fue el trabajo?'),
        children: [
          for (var i = 5; i >= 1; i--)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, i),
              child: Text(stars(i), style: const TextStyle(fontSize: 24)),
            ),
        ],
      ),
    );
    if (rating == null || !mounted) return;
    final comment = await askText(context, 'Comentario (puede quedar vacío)');
    if (comment == null || !mounted) return;
    await _do(() => widget.work.addReview(b.id, b.otherId, rating, comment));
  }

  Future<void> _do(Future<void> Function() action) async {
    await guarded(context, action);
    if (mounted) _reload();
  }

  Future<void> _quote(Booking b) async {
    final text = await askText(context, 'Precio en pesos', keyboard: TextInputType.number);
    if (text == null || !mounted) return;
    final amount = int.tryParse(text.replaceAll('.', ''));
    if (amount == null || amount <= 0) return showMessage(context, 'Escribe solo números.');
    await _do(() => widget.work.quote(b.id, amount));
  }

  List<Widget> _actions(Booking b) {
    Widget button(String label, String status) => FilledButton(
          onPressed: () => _do(() => widget.work.changeStatus(b.id, status)),
          child: Text(label),
        );
    return [
      if (!b.iAmClient && b.status == 'pending') ...[
        if (b.price == null)
          FilledButton(onPressed: () => _quote(b), child: const Text('Poner precio'))
        else
          button('Aceptar', 'accepted'),
        button('Rechazar', 'rejected'),
      ],
      if (!b.iAmClient && b.status == 'accepted') button('Empezar trabajo', 'in_progress'),
      if (b.iAmClient && b.status == 'in_progress') button('Confirmar terminado', 'completed'),
      if (b.iAmClient && b.status == 'completed' && !_reviewed.contains(b.id))
        FilledButton(onPressed: () => _rate(b), child: const Text('Calificar')),
      if (b.status == 'accepted' || (b.status == 'pending' && b.iAmClient))
        button('Cancelar', 'cancelled'),
      OutlinedButton(
        onPressed: () => openChat(context, widget.work, b.otherId, b.otherName),
        child: const Text('Chat'),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Mis contrataciones'),
          actions: [
            IconButton(tooltip: 'Actualizar', icon: const Icon(Icons.refresh), onPressed: _reload),
          ],
        ),
        body: LoadedList<Booking>(
          future: _bookings,
          onRetry: _reload,
          empty: 'Aún no tienes contrataciones.',
          itemBuilder: (b) => Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${b.service} · ${_statusNames[b.status] ?? b.status}'),
                  Text('${b.iAmClient ? 'Profesional' : 'Cliente'}: ${b.otherName}'),
                  Text(dateTimeText(b.when)),
                  Text(b.price == null ? 'Precio por definir' : money(b.price!)),
                  Text('Pago: ${paymentNames[b.payment] ?? b.payment}'),
                  if (b.note.isNotEmpty) Text(b.note),
                  Wrap(spacing: 8, children: _actions(b)),
                ],
              ),
            ),
          ),
        ),
      );
}
