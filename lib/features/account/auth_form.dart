import 'package:flutter/material.dart';

import '../../data/account_service.dart';
import 'account_screen.dart';
import 'comuna_field.dart';
import 'validators.dart';

class AuthForm extends StatefulWidget {
  const AuthForm({
    super.key,
    required this.accounts,
    required this.onSignedIn,
    this.register = false,
    this.company = false,
  });

  final bool register;
  final bool company;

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
  final _username = TextEditingController();
  late bool _company = widget.company;
  final _password = TextEditingController();
  int? _comunaId;
  List<Comuna> _comunas = const [];
  late bool _registering = widget.register;
  bool _busy = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    if (_registering) _loadComunas();
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _password, _username]) {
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
        final username = _username.text.trim().toLowerCase();
        if (!await widget.accounts.usernameAvailable(username)) {
          if (mounted) showMessage(context, 'Ese nombre de usuario ya está ocupado.');
          return;
        }
        final signedIn = await widget.accounts.signUp(
          email: email,
          password: _password.text,
          fullName: _name.text.trim(),
          phone: normalizePhone(_phone.text)!,
          comunaId: _comunaId!,
          username: username,
          isCompany: _company,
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
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('Cliente')),
                  ButtonSegment(value: true, label: Text('Empresa')),
                ],
                selected: {_company},
                onSelectionChanged: (v) => setState(() => _company = v.first),
              ),
              TextFormField(
                controller: _username,
                autocorrect: false,
                decoration: const InputDecoration(labelText: 'Nombre de usuario'),
                validator: validateUsername,
              ),
              TextFormField(
                controller: _name,
                decoration: InputDecoration(
                    labelText: _company ? 'Nombre de la empresa' : 'Nombre completo'),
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
              decoration: InputDecoration(
                  labelText: _registering ? 'Correo' : 'Usuario o correo'),
              validator: _registering
                  ? validateEmail
                  : (v) => (v ?? '').trim().isEmpty ? 'Escribe tu usuario o correo' : null,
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
