import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/theme.dart';
import 'data/account_service.dart';
import 'features/home/home_screen.dart';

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
  ));
}

Future<List<String>> _categoriesFromSupabase() async {
  final rows = await Supabase.instance.client
      .from('categories')
      .select('name')
      .eq('is_active', true)
      .order('sort_order', ascending: true);
  return [for (final row in rows) row['name'] as String];
}

class ConectaApp extends StatelessWidget {
  const ConectaApp({super.key, this.loadCategories, this.accounts});

  final Future<List<String>> Function()? loadCategories;

  final AccountService? accounts;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'CONECTA',
        debugShowCheckedModeBanner: false,
        theme: conectaTheme,
        home: HomeScreen(loadCategories: loadCategories, accounts: accounts),
      );
}
