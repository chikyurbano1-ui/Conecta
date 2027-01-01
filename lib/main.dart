import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/theme.dart';
import 'data/account_service.dart';
import 'data/directory.dart';
import 'features/home/home_screen.dart';
import 'features/welcome/welcome_screen.dart';

// Se entregan al compilar con --dart-define. La clave "anon/publishable" es
// pública por diseño; la clave "service_role/secret" NUNCA va en la app.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final configured = supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;
  if (configured) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  }
  runApp(ConectaApp(
    loadCategories: configured ? _categoriesFromSupabase : null,
    accounts: configured ? SupabaseAccountService() : null,
    search: configured ? _searchProviders : null,
  ));
}

Future<List<Category>> _categoriesFromSupabase() => SupabaseAccountService().categories();

Future<List<Provider>> _searchProviders(int? categoryId, String query) async {
  final rows = await Supabase.instance.client.rpc<List<dynamic>>('search_providers',
      params: {'p_category': categoryId, 'p_query': query});
  return [
    for (final r in rows.cast<Map<String, dynamic>>())
      Provider(
        id: r['id'] as String,
        name: r['name'] as String,
        headline: r['headline'] as String,
        bio: (r['bio'] as String?) ?? '',
        comuna: (r['comuna'] as String?) ?? '',
        category: (r['category'] as String?) ?? '',
        address: r['address'] as String?,
      )
  ];
}

class ConectaApp extends StatefulWidget {
  const ConectaApp({super.key, this.loadCategories, this.accounts, this.search});

  final ProviderSearch? search;

  final Future<List<Category>> Function()? loadCategories;

  final AccountService? accounts;

  @override
  State<ConectaApp> createState() => _ConectaAppState();
}

class _ConectaAppState extends State<ConectaApp> {
  bool _skipWelcome = false;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'CONECTA',
        debugShowCheckedModeBanner: false,
        theme: conectaTheme,
        home: _home(),
      );

  Widget _home() {
    final accounts = widget.accounts;
    if (accounts != null && !accounts.signedIn && !_skipWelcome) {
      return WelcomeScreen(
        accounts: accounts,
        onDone: () => setState(() => _skipWelcome = true),
      );
    }
    return HomeScreen(
      loadCategories: widget.loadCategories,
      accounts: accounts,
      search: widget.search,
    );
  }
}
