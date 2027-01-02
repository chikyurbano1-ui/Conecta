import 'package:flutter/material.dart';

import '../../core/appear.dart';
import '../../core/theme.dart';
import '../../data/account_service.dart';
import '../account/account_screen.dart';

/// Primera pantalla sin sesión: elegir cuenta de cliente o de empresa.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.accounts, required this.onDone});

  final AccountService accounts;

  /// Se llama cuando hay sesión o la persona prefiere solo mirar.
  final VoidCallback onDone;

  Future<void> _open(BuildContext context, {bool register = false, bool company = false}) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AccountScreen(accounts: accounts, register: register, company: company),
    ));
    if (accounts.signedIn) onDone();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF32156B), ConectaColors.black],
              stops: [0, 0.7],
            ),
          ),
          child: SafeArea(
            child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: [
                    const Appear(
                      child: Icon(Icons.hub, size: 72, color: ConectaColors.lilac),
                    ),
                    const Text(
                      'CONECTA',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: ConectaColors.lilac,
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                      ),
                    ),
                    const Appear(
                      order: 3,
                      child: Text('Encuentra y ofrece servicios cerca de ti.',
                          textAlign: TextAlign.center),
                    ),
                    FilledButton.icon(
                      onPressed: () => _open(context, register: true),
                      icon: const Icon(Icons.person),
                      label: const Text('Cuenta de cliente'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _open(context, register: true, company: true),
                      icon: const Icon(Icons.storefront),
                      label: const Text('Cuenta de empresa'),
                    ),
                    TextButton(
                      onPressed: () => _open(context),
                      child: const Text('Ya tengo cuenta'),
                    ),
                    TextButton(onPressed: onDone, child: const Text('Mirar sin cuenta')),
                    const Text(
                      'Gratis por ahora. Más adelante tendrá un costo y lo avisaremos antes.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
          ),
        ),
      );
}
