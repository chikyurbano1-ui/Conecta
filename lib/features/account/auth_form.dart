import 'package:flutter/material.dart';

import '../../data/account_service.dart';
import 'account_screen.dart';
import 'comuna_field.dart';
import 'validators.dart';

class AuthForm extends StatefulWidget {
  const AuthForm({super.key, required this.accounts, required this.onSignedIn});

  final AccountService accounts;
  final VoidCallback onSignedIn;

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  int? _comunaId;
  List<Comuna> _comunas = const [];
  bool _registering = false;
  bool _busy = false;
  String? _notice;

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _toggle() async {
    setState(() {
      _registering = !_registering;
      _notice = null;
    });
    if (_registering && _comunas.isEmpty) await _loadComunas();
  }

  Future<void> _loadComunas() async {
    try {
      final list = await widget.accounts.comunas();
      if (mounted) setState(() => _comunas = list);
    } catch (_) {
      if (mounted) showMessage(context, 'No pudimos cargar las comunas.');
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final email = _email.text.trim();
      if (_registering) {
        final signedIn = await widget.accounts.signUp(
          email: email,
          password: _password.text,
          fullName: _name.text.trim(),
          phone: normalizePhone(_phone.text)!,
          comunaId: _comunaId!,
        );
        if (!mounted) return;
        if (signedIn) {
          widget.onSignedIn();
        } else {
          setState(() {
            _registering = false;
            _notice = 'Revisa tu correo, confirma la cuenta y luego ingresa aquí.';
          });
        }
      } else {
        await widget.accounts.signIn(email, _password.text);
        if (mounted) widget.onSignedIn();
      }
    } on AccountError catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) showMessage(context, 'Sin conexión. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (_notice != null) Text(_notice!),
            if (_registering) ...[
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nombre completo'),
                validator: validateName,
              ),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Teléfono'),
                validator: validatePhone,
              ),
              ComunaField(
                comunas: _comunas,
                value: _comunaId,
                onChanged: (v) => _comunaId = v,
              ),
            ],
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Correo'),
              validator: validateEmail,
            ),
            TextFormField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Contraseña'),
              validator: _registering
                  ? validatePassword
                  : (v) => (v ?? '').isEmpty ? 'Escribe tu contraseña' : null,
            ),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_registering ? 'Crear cuenta' : 'Ingresar'),
            ),
            TextButton(
              onPressed: _busy ? null : _toggle,
              child: Text(_registering ? 'Ya tengo cuenta' : 'Crear una cuenta nueva'),
            ),
          ],
        ),
      );
}
