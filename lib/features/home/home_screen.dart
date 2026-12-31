import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/account_service.dart';
import '../account/account_screen.dart';

/// Inicio de la Etapa 1: muestra las categorías reales de la base de datos.
/// El filtro actúa solo sobre categorías; la búsqueda de servicios es Etapa 3.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.loadCategories, this.accounts});

  final AccountService? accounts;

  final Future<List<String>> Function()? loadCategories;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<List<String>>? _categories;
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
            if (widget.accounts case final accounts?)
              IconButton(
                tooltip: 'Mi cuenta',
                icon: const Icon(Icons.person_outline),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => AccountScreen(accounts: accounts),
                )),
              ),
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
                    onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Filtrar categorías',
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Categorías', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  _buildCategories(),
                  const SizedBox(height: 24),
                  const Text(
                    'Versión en construcción: la búsqueda de profesionales y '
                    'las contrataciones todavía no están disponibles.',
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _buildCategories() {
    if (_categories == null) {
      return const Text('Falta configurar la conexión con Supabase.');
    }
    return FutureBuilder<List<String>>(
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
        final names = snapshot.data!
            .where((n) => n.toLowerCase().contains(_query))
            .toList();
        if (names.isEmpty) return const Text('No hay categorías que coincidan.');
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final name in names)
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Text(name),
                ),
              ),
          ],
        );
      },
    );
  }
}
