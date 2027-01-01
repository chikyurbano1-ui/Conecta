import 'package:flutter/material.dart';

import '../../data/work_service.dart';
import '../account/account_screen.dart';
import 'common.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.work,
    required this.chatId,
    required this.otherId,
    required this.otherName,
    this.support = false,
  });

  /// Chat con soporte: chatId es el id de quien pide ayuda.
  final bool support;

  final WorkService work;
  final String chatId;
  final String otherId;
  final String otherName;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final Stream<List<Message>> _messages = widget.support
      ? widget.work.supportMessages(widget.chatId)
      : widget.work.messages(widget.chatId);
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty) return;
    _text.clear();
    final sent = await guarded(
        context,
        () => widget.support
            ? widget.work.sendSupport(widget.chatId, body)
            : widget.work.send(widget.chatId, body));
    if (!sent && mounted) _text.text = body;
  }

  Future<void> _menu(String choice) async {
    if (choice == 'report') {
      final reason = await askText(context, '¿Qué pasó?');
      if (reason == null || !mounted) return;
      if (reason.length < 5) return showMessage(context, 'Cuenta un poco más.');
      if (await guarded(context, () => widget.work.report(widget.otherId, reason)) && mounted) {
        showMessage(context, 'Denuncia enviada');
      }
    } else if (await guarded(context, () => widget.work.block(widget.otherId)) && mounted) {
      showMessage(context, 'Usuario bloqueado');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.otherName),
          actions: [
            if (!widget.support)
              PopupMenuButton<String>(
              onSelected: _menu,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'report', child: Text('Denunciar')),
                PopupMenuItem(value: 'block', child: Text('Bloquear')),
              ],
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: StreamBuilder<List<Message>>(
                  stream: _messages,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Center(child: Text('No se pudo cargar el chat.'));
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final list = snapshot.data!;
                    return ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(12),
                      itemCount: list.length,
                      itemBuilder: (context, i) {
                        final m = list[list.length - 1 - i];
                        final mine = m.senderId == widget.work.myId;
                        return Align(
                          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                          child: Card(
                            color: mine ? Theme.of(context).colorScheme.primaryContainer : null,
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Text(m.body),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      maxLength: 2000,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(hintText: 'Mensaje', counterText: ''),
                    ),
                  ),
                  IconButton(tooltip: 'Enviar', icon: const Icon(Icons.send), onPressed: _send),
                ]),
              ),
            ],
          ),
        ),
      );
}

Future<void> openChat(
    BuildContext context, WorkService work, String otherId, String otherName) async {
  late String id;
  if (!await guarded(context, () async => id = await work.openChat(otherId))) return;
  if (!context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => ChatScreen(work: work, chatId: id, otherId: otherId, otherName: otherName),
  ));
}
