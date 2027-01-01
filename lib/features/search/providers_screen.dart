import 'package:flutter/material.dart';

import '../../data/account_service.dart';
import '../../data/directory.dart';
import '../work/provider_screen.dart';

/// Profesionales verificados de una categoría o de una búsqueda.
class ProvidersScreen extends StatefulWidget {
  const ProvidersScreen({
    super.key,
    required this.search,
    required this.title,
    this.accounts,
    this.categoryId,
    this.query = '',
  });

  final ProviderSearch search;
  final AccountService? accounts;
  final String title;
  final int? categoryId;
  final String query;

  @override
  State<ProvidersScreen> createState() => _ProvidersScreenState();
}

class _ProvidersScreenState extends State<ProvidersScreen> {
  late Future<List<Provider>> _results = widget.search(widget.categoryId, widget.query);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: FutureBuilder<List<Provider>>(
          future: _results,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: TextButton(
                  onPressed: () => setState(() {
                    _results = widget.search(widget.categoryId, widget.query);
                  }),
                  child: const Text('Reintentar'),
                ),
              );
            }
            final people = snapshot.data!;
            if (people.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Todavía no hay profesionales verificados aquí.'),
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final p in people)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: ListTile(
                        onTap: widget.accounts == null
                            ? null
                            : () => Navigator.of(context).push(MaterialPageRoute<void>(
                                  builder: (_) => ProviderScreen(
                                      accounts: widget.accounts!, provider: p),
                                )),
                        leading: const Icon(Icons.verified_outlined),
                        title: Text('${p.headline} · ${p.name}'),
                        subtitle: Text([p.category, p.comuna, p.address ?? '', p.bio]
                            .where((t) => t.isNotEmpty)
                            .join('\n')),
                      ),
                    ),
                  ),
                const Text('Toca un profesional para chatear o contratar.'),
              ],
            );
          },
        ),
      );
}
