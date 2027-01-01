import 'package:flutter/material.dart';

import '../../data/work_service.dart';
import '../account/account_screen.dart';
import 'common.dart';

/// Mensajes sugeridos: tocar uno lo escribe en la caja; la persona decide si enviarlo.
const _askProfessional = [
  'Hola, ¿tienes hora disponible esta semana?',
  'Hola, ¿cuánto cuesta el servicio?',
  'Hola, ¿atiendes a domicilio?',
  '¿Qué medios de pago recibes?',
];
const _answerClient = [
  'Hola, gracias por escribir. ¿En qué te ayudo?',
  'Sí, tengo hora. ¿Qué día te acomoda?',
  '¿Me indicas tu comuna y lo que necesitas?',
];
const _askSupport = [
  'Hola, no puedo subir mis documentos.',
  'Mi solicitud lleva tiempo en revisión.',
  'Quiero denunciar un problema con un usuario.',
  'Tengo una duda sobre el pago.',
];
const _answerSupport = [
  'Hola, ya lo estamos revisando.',
  '¿Nos cuentas un poco más de lo que pasó?',
  'Quedó solucionado. ¿Necesitas algo más?',
];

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

  /// Solo mientras la persona no ha escrito en este chat.
  List<String> _suggestions(List<Message> list) {
    if (widget.support) {
      // En soporte, quien no es dueño del hilo es un administrador.
      if (widget.chatId != widget.work.myId) {
        return list.isNotEmpty && list.last.senderId == widget.chatId
            ? _answerSupport
            : const [];
      }
    }
    if (list.any((m) => m.senderId == widget.work.myId)) return const [];
    if (widget.support) return _askSupport;
    return list.isEmpty ? _askProfessional : _answerClient;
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
                    final messages = ListView.builder(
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
                    return Column(children: [
                      Expanded(child: messages),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Wrap(spacing: 8, runSpacing: 4, children: [
                          for (final text in _suggestions(list))
                            ActionChip(label: Text(text), onPressed: () => _text.text = text),
                        ]),
                      ),
                    ]);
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
