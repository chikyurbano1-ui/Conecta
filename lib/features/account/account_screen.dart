import 'package:flutter/material.dart';

import '../../data/account_service.dart';
import 'auth_form.dart';
import 'profile_forms.dart';

/// Muestra el ingreso o el perfil según haya sesión.
class AccountScreen extends StatefulWidget {
  const AccountScreen(
      {super.key, required this.accounts, this.register = false, this.company = false});

  final bool register;
  final bool company;

  final AccountService accounts;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final signedIn = widget.accounts.signedIn;
    return Scaffold(
      appBar: AppBar(title: Text(signedIn ? 'Mi cuenta' : 'Ingresar')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: signedIn
                  ? ProfileForms(accounts: widget.accounts, onSignedOut: _refresh)
                  : AuthForm(
                      accounts: widget.accounts,
                      onSignedIn: _refresh,
                      register: widget.register,
                      company: widget.company,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
