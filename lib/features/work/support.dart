import 'package:flutter/material.dart';

import '../../data/account_service.dart';
import '../../data/work_service.dart';
import 'chat_screen.dart';
import 'common.dart';

/// Los administradores ven la bandeja; los demás, su chat con soporte.
Future<void> openSupport(BuildContext context, AccountService accounts) async {
  var admin = false;
  if (!await guarded(context, () async => admin = await accounts.isAdmin())) return;
  if (!context.mounted) return;
  final work = accounts.work;
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => admin
        ? SupportInbox(work: work)
        : ChatScreen(
            work: work, chatId: work.myId, otherId: '', otherName: 'Soporte', support: true),
  ));
}

class SupportInbox extends StatefulWidget {
  const SupportInbox({super.key, required this.work});
  final WorkService work;

  @override
  State<SupportInbox> createState() => _SupportInboxState();
}

class _SupportInboxState extends State<SupportInbox> {
  late Future<List<ChatSummary>> _threads = widget.work.supportThreads();

  void _reload() => setState(() {
        _threads = widget.work.supportThreads();
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Soporte'),
          actions: [
            IconButton(tooltip: 'Actualizar', icon: const Icon(Icons.refresh), onPressed: _reload),
          ],
        ),
        body: LoadedList<ChatSummary>(
          future: _threads,
          onRetry: _reload,
          empty: 'Nadie ha pedido ayuda todavía.',
          itemBuilder: (t) => Card(
            child: ListTile(
              title: Text(t.otherName),
              subtitle: Text(t.last, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ChatScreen(
                      work: widget.work,
                      chatId: t.id,
                      otherId: '',
                      otherName: t.otherName,
                      support: true),
                ));
                if (mounted) _reload();
              },
            ),
          ),
        ),
      );
}
