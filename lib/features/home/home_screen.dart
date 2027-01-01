import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/account_service.dart';
import '../../data/directory.dart';
import '../account/account_screen.dart';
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

  @override
  void initState() {
    super.initState();
    _categories = widget.loadCategories?.call();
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
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => AccountScreen(accounts: accounts),
                )),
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
                    'Versión en construcción: los pagos dentro de la app '
                    'todavía no están disponibles.',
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
  void _private(AccountService accounts, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => accounts.signedIn ? screen : AccountScreen(accounts: accounts),
    ));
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
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in found)
              Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _open(category.name, categoryId: category.id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Text(category.name),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
