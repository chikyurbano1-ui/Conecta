import 'package:flutter/material.dart';

import '../../data/work_service.dart';
import 'chat_screen.dart';
import 'common.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key, required this.work});
  final WorkService work;

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  late Future<List<ChatSummary>> _chats = widget.work.myChats();

  void _reload() => setState(() {
        _chats = widget.work.myChats();
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Mis chats')),
        body: LoadedList<ChatSummary>(
          future: _chats,
          onRetry: _reload,
          empty: 'Aún no tienes chats.',
          itemBuilder: (c) => Card(
            child: ListTile(
              title: Text(c.otherName),
              subtitle: Text(c.last, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () async {
                await openChat(context, widget.work, c.otherId, c.otherName);
                if (mounted) _reload();
              },
            ),
          ),
        ),
      );
}
