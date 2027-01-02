import 'package:flutter/material.dart';

import '../../core/appear.dart';
import '../../core/category_icon.dart';
import '../../core/theme.dart';
import '../../data/account_service.dart';
import '../../data/directory.dart';
import '../account/account_screen.dart';
import '../account/admin_screen.dart';
import '../account/notices_screen.dart';
import '../account/users_screen.dart';
import '../search/providers_screen.dart';
import '../work/bookings_screen.dart';
import '../work/chats_screen.dart';
import '../work/support.dart';

/// Inicio: categorías reales y búsqueda de profesionales verificados.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.loadCategories, this.accounts, this.search});

  final ProviderSearch? search;

  final AccountService? accounts;

  final Future<List<Category>> Function()? loadCategories;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<List<Category>>? _categories;
  String _query = '';

  /// Documentos pendientes; null si quien mira no es administrador.
  int? _pending;
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _categories = widget.loadCategories?.call();
    _refresh();
  }

  /// Avisos sin leer y, para administradores, solicitudes pendientes.
  Future<void> _refresh() async {
    final accounts = widget.accounts;
    if (accounts == null) return;
    int? pending;
    var unread = 0;
    try {
      if (accounts.signedIn) {
        unread = (await accounts.notices()).where((n) => !n.read).length;
      }
      if (accounts.signedIn && await accounts.isAdmin()) {
        pending = (await accounts.pendingDocuments()).length;
      }
    } catch (_) {
      // Sin conexión: no se muestra el acceso; se reintenta al volver.
    }
    if (mounted) {
      setState(() {
        _pending = pending;
        _unread = unread;
      });
    }
  }

  void _retry() => setState(() {
        _categories = widget.loadCategories?.call();
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          actions: [
            if (widget.accounts case final accounts?) ...[
              IconButton(
                tooltip: 'Avisos',
                icon: Badge(
                  isLabelVisible: _unread > 0,
                  label: Text('$_unread'),
                  child: const Icon(Icons.notifications_outlined),
                ),
                onPressed: () => _private(accounts, NoticesScreen(accounts: accounts)),
              ),
              IconButton(
                tooltip: 'Mis contrataciones',
                icon: const Icon(Icons.event_note_outlined),
                onPressed: () => _private(accounts, BookingsScreen(work: accounts.work)),
              ),
              IconButton(
                tooltip: 'Mis chats',
                icon: const Icon(Icons.chat_bubble_outline),
                onPressed: () => _private(accounts, ChatsScreen(work: accounts.work)),
              ),
              IconButton(
                tooltip: 'Mi cuenta',
                icon: const Icon(Icons.person_outline),
                onPressed: () async {
                  await Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => AccountScreen(accounts: accounts),
                  ));
                  await _refresh();
                },
              ),
            ],
          ],
          title: const Text(
            'CONECTA',
            style: TextStyle(
              color: ConectaColors.lilac,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Al buscar se recoge, para dejar los resultados a la vista.
                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    child: _query.isEmpty ? const _Hero() : const SizedBox(width: double.infinity),
                  ),
                  if (_pending case final pending?) ...[
                    FilledButton.icon(
                      onPressed: () async {
                        await Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => AdminScreen(accounts: widget.accounts!),
                        ));
                        await _refresh();
                      },
                      icon: const Icon(Icons.fact_check_outlined),
                      label: Text('Solicitudes por revisar ($pending)'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => UsersScreen(accounts: widget.accounts!),
                        ));
                        await _refresh();
                      },
                      icon: const Icon(Icons.group_outlined),
                      label: const Text('Usuarios'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    onChanged: (v) => setState(() => _query = v.trim()),
                    textInputAction: TextInputAction.search,
                    onSubmitted: (v) => _open(v.trim(), query: v.trim()),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Buscar: electricista, barbero…',
                    ),
                  ),
                  // El hueco queda siempre: si no, la lista de categorías se recrea.
                  Visibility(
                    visible: _query.isNotEmpty && widget.search != null,
                    child: TextButton.icon(
                      onPressed: () => _open(_query, query: _query),
                      icon: const Icon(Icons.person_search),
                      label: Text('Ver profesionales: $_query'),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Categorías', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  _buildCategories(),
                  if (widget.accounts case final accounts?) ...[
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      onPressed: () => accounts.signedIn
                          ? openSupport(context, accounts)
                          : _private(accounts, const SizedBox()),
                      icon: const Icon(Icons.support_agent),
                      label: const Text('Ayuda y soporte'),
                    ),
                  ],
                  const SizedBox(height: 24),
                  const Text(
                    'CONECTA es gratis por ahora. Más adelante tendrá un costo, '
                    'y lo avisaremos antes. El pago del servicio es en efectivo.',
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  void _open(String title, {int? categoryId, String query = ''}) {
    final search = widget.search;
    if (search == null || title.isEmpty) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ProvidersScreen(
        search: search,
        accounts: widget.accounts,
        title: title,
        categoryId: categoryId,
        query: query,
      ),
    ));
  }

  /// Pantallas que requieren sesión: sin ella se abre el ingreso.
  Future<void> _private(AccountService accounts, Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => accounts.signedIn ? screen : AccountScreen(accounts: accounts),
    ));
    await _refresh();
  }

  Widget _buildCategories() {
    if (_categories == null) {
      return const Text('Falta configurar la conexión con Supabase.');
    }
    return FutureBuilder<List<Category>>(
      future: _categories,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Column(children: [
            const Text('No pudimos cargar las categorías.'),
            TextButton(onPressed: _retry, child: const Text('Reintentar')),
          ]);
        }
        final found = snapshot.data!.where((c) => c.matches(_query)).toList();
        if (found.isEmpty) return const Text('No hay categorías que coincidan.');
        return LayoutBuilder(builder: (context, box) {
          final columns = (box.maxWidth / 130).floor().clamp(2, 5);
          final width = (box.maxWidth - 10 * (columns - 1)) / columns;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (i, category) in found.indexed)
                SizedBox(
                  key: ValueKey(category.id),
                  width: width,
                  child: Appear(
                    order: i,
                    child: Card(
                      margin: EdgeInsets.zero,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _open(category.name, categoryId: category.id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                          child: Column(spacing: 8, children: [
                            Icon(categoryIcon(category.name),
                                color: ConectaColors.lilac, size: 28),
                            Text(category.name,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        });
      },
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) => Appear(
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [ConectaColors.purple, Color(0xFF3B1A78)],
            ),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text('¿Qué necesitas hoy?',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              Text('Servicios con documentos revisados.'),
            ],
          ),
        ),
      );
}
