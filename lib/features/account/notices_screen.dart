import 'package:flutter/material.dart';

import '../../data/account_service.dart';
import '../work/common.dart';

class NoticesScreen extends StatefulWidget {
  const NoticesScreen({super.key, required this.accounts});
  final AccountService accounts;

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  late Future<List<Notice>> _notices = _load();

  /// Se listan con su estado y recién después se marcan como leídos.
  Future<List<Notice>> _load() async {
    final notices = await widget.accounts.notices();
    if (notices.any((n) => !n.read)) await widget.accounts.markNoticesRead();
    return notices;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Avisos')),
        body: LoadedList<Notice>(
          future: _notices,
          onRetry: () => setState(() {
            _notices = _load();
          }),
          empty: 'No tienes avisos.',
          itemBuilder: (n) => Card(
            child: ListTile(
              leading: Icon(n.read ? Icons.notifications_none : Icons.notifications_active),
              title: Text(n.text,
                  style: n.read ? null : const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      );
}
