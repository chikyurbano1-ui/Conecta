import 'package:flutter/material.dart';

import '../../data/account_service.dart';
import '../account/account_screen.dart';

/// Ejecuta una acción y muestra el error si falla. Devuelve true si resultó.
Future<bool> guarded(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } on AccountError catch (e) {
    if (context.mounted) showMessage(context, e.message);
  } catch (_) {
    if (context.mounted) showMessage(context, 'Sin conexión. Intenta de nuevo.');
  }
  return false;
}

Future<String?> askText(BuildContext context, String title,
        {TextInputType keyboard = TextInputType.text}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _AskDialog(title: title, keyboard: keyboard),
    );

class _AskDialog extends StatefulWidget {
  const _AskDialog({required this.title, required this.keyboard});
  final String title;
  final TextInputType keyboard;

  @override
  State<_AskDialog> createState() => _AskDialogState();
}

class _AskDialogState extends State<_AskDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: TextField(controller: _text, keyboardType: widget.keyboard, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(context, _text.text.trim()),
            child: const Text('Aceptar'),
          ),
        ],
      );
}

/// Lista que se carga de la base, con reintento y texto cuando está vacía.
class LoadedList<T> extends StatelessWidget {
  const LoadedList({
    super.key,
    required this.future,
    required this.onRetry,
    required this.empty,
    required this.itemBuilder,
  });

  final Future<List<T>> future;
  final VoidCallback onRetry;
  final String empty;
  final Widget Function(T item) itemBuilder;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<T>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: TextButton(onPressed: onRetry, child: const Text('Reintentar')));
          }
          final items = snapshot.data!;
          if (items.isEmpty) return Center(child: Text(empty));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [for (final item in items) itemBuilder(item)],
          );
        },
      );
}
