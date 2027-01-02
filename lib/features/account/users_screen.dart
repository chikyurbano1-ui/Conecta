import 'package:flutter/material.dart';

import '../../data/account_service.dart';
import '../../data/directory.dart';
import '../work/common.dart';
import 'account_screen.dart';

String _state(ManagedUser u) {
  if (u.isAdmin) return 'Administrador';
  if (!u.suspended) return 'Activa';
  final until = u.until;
  return until == null ? 'Suspendida' : 'Suspendida hasta ${until.day}/${until.month}/${until.year}';
}

/// Todas las cuentas, con buscador. Solo para administradores.
class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key, required this.accounts});
  final AccountService accounts;

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  late Future<List<ManagedUser>> _users = widget.accounts.users();
  String _query = '';

  void _reload() => setState(() {
        _users = widget.accounts.users();
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Usuarios')),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (v) => setState(() => _query = plain(v)),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Nombre o correo',
              ),
            ),
          ),
          Expanded(
            child: LoadedList<ManagedUser>(
              future: _users,
              onRetry: _reload,
              empty: 'No hay usuarios.',
              itemBuilder: (u) => plain('${u.name} ${u.email} ${u.username}').contains(_query)
                  ? Card(
                      child: ListTile(
                        title: Text(u.name),
                        subtitle: Text('${u.email}\n${_state(u)}'),
                        onTap: () async {
                          await Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => UserScreen(accounts: widget.accounts, user: u),
                          ));
                          if (mounted) _reload();
                        },
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ]),
      );
}

class UserScreen extends StatefulWidget {
  const UserScreen({super.key, required this.accounts, required this.user});
  final AccountService accounts;
  final ManagedUser user;

  @override
  State<UserScreen> createState() => _UserScreenState();
}

class _UserScreenState extends State<UserScreen> {
  late final Future<List<UserDocument>> _documents =
      widget.accounts.userDocuments(widget.user.id);

  /// Vuelve a la lista solo si la acción resultó.
  Future<void> _apply(Future<void> Function() action, String done) async {
    if (!await guarded(context, action) || !mounted) return;
    showMessage(context, done);
    Navigator.of(context).pop();
  }

  Future<void> _suspend() async {
    final text = await askText(context, '¿Cuántos días? (0 = sin fecha)',
        keyboard: TextInputType.number);
    if (text == null || !mounted) return;
    final days = int.tryParse(text);
    if (days == null || days < 0 || days > 3650) {
      return showMessage(context, 'Escribe un número de días.');
    }
    await _apply(() => widget.accounts.setSuspension(widget.user.id, days), 'Cuenta suspendida');
  }

  Future<void> _delete() async {
    final u = widget.user;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿Eliminar a ${u.name}?'),
        content: Text('Se borran su cuenta, fotos, chats y ${u.bookings} contrataciones. '
            'No se puede deshacer.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true), child: const Text('Sí, eliminar')),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    await _apply(() => widget.accounts.deleteUser(u.id), 'Cuenta eliminada');
  }

  Future<void> _view(UserDocument doc) => guarded(context, () async {
        final url = await widget.accounts.documentUrl(doc.path);
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (_) => Dialog(child: InteractiveViewer(child: Image.network(url))),
        );
      });

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    return Scaffold(
      appBar: AppBar(title: Text(u.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final line in [
            u.email,
            if (u.username.isNotEmpty) 'Usuario: ${u.username}',
            if (u.phone.isNotEmpty) 'Teléfono: ${u.phone}',
            if (u.category.isNotEmpty) 'Categoría: ${u.category}',
            'Contrataciones: ${u.bookings}',
            _state(u),
          ])
            Text(line),
          FutureBuilder<List<UserDocument>>(
            future: _documents,
            builder: (context, s) => Column(
              children: [
                for (final d in s.data ?? const <UserDocument>[])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(d.title),
                    subtitle: Text(switch (d.status) {
                      'verified' => 'Aprobado',
                      'rejected' => 'Rechazado',
                      _ => 'En revisión',
                    }),
                    trailing: TextButton(
                        onPressed: () => _view(d), child: const Text('Ver foto')),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Entre administradores no se suspenden ni se eliminan.
          if (!u.isAdmin) ...[
            if (u.suspended)
              FilledButton(
                onPressed: () => _apply(
                    () => widget.accounts.setSuspension(u.id, null), 'Cuenta reactivada'),
                child: const Text('Reactivar'),
              )
            else
              FilledButton.tonal(onPressed: _suspend, child: const Text('Suspender')),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _delete, child: const Text('Eliminar cuenta')),
          ],
        ],
      ),
    );
  }
}
