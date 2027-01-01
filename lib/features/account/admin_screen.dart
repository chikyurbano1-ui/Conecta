import 'package:flutter/material.dart';

import '../../data/account_service.dart';
import '../work/common.dart';
import 'account_screen.dart';

/// Documentos por revisar. La base de datos solo deja aprobar a administradores.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, required this.accounts});

  final AccountService accounts;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late Future<List<PendingDocument>> _pending = widget.accounts.pendingDocuments();
  bool _busy = false;

  void _reload() => setState(() {
        _pending = widget.accounts.pendingDocuments();
      });

  Future<void> _view(PendingDocument doc) async {
    try {
      final url = await widget.accounts.documentUrl(doc.path);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => Dialog(
          child: InteractiveViewer(
            child: Image.network(
              url,
              errorBuilder: (_, __, ___) => const Padding(
                padding: EdgeInsets.all(24),
                child: Text('No se puede mostrar este archivo.'),
              ),
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted) showMessage(context, 'No se pudo abrir el documento.');
    }
  }

  Future<void> _review(PendingDocument doc, bool approve) async {
    var reason = '';
    if (!approve) {
      final text = await askText(context, 'Motivo del rechazo');
      if (text == null || !mounted) return;
      reason = text;
    }
    setState(() => _busy = true);
    try {
      await widget.accounts.reviewDocument(doc.id, approve, reason);
      if (mounted) showMessage(context, approve ? 'Aprobado' : 'Rechazado');
    } on AccountError catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) showMessage(context, 'Sin conexión. Intenta de nuevo.');
    } finally {
      if (mounted) {
        _busy = false;
        _reload();
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Revisar documentos')),
        body: FutureBuilder<List<PendingDocument>>(
          future: _pending,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: TextButton(onPressed: _reload, child: const Text('Reintentar')),
              );
            }
            final docs = snapshot.data!;
            if (docs.isEmpty) return const Center(child: Text('No hay nada por revisar.'));
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final doc in docs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${doc.title} · ${doc.person}'),
                            Text(doc.detail),
                            Wrap(spacing: 8, children: [
                              TextButton(
                                onPressed: () => _view(doc),
                                child: const Text('Ver foto'),
                              ),
                              FilledButton(
                                onPressed: _busy ? null : () => _review(doc, true),
                                child: const Text('Aprobar'),
                              ),
                              OutlinedButton(
                                onPressed: _busy ? null : () => _review(doc, false),
                                child: const Text('Rechazar'),
                              ),
                            ]),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}
