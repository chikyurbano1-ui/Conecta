import 'package:flutter/material.dart';

import '../../data/account_service.dart';
import 'account_screen.dart';
import 'comuna_field.dart';
import 'validators.dart';

class ProfileForms extends StatefulWidget {
  const ProfileForms({super.key, required this.accounts, required this.onSignedOut});

  final AccountService accounts;
  final VoidCallback onSignedOut;

  @override
  State<ProfileForms> createState() => _ProfileFormsState();
}

class _ProfileFormsState extends State<ProfileForms> {
  final _personal = GlobalKey<FormState>();
  final _pro = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _headline = TextEditingController();
  final _bio = TextEditingController();
  int? _comunaId;
  int? _proComunaId;
  List<Comuna> _comunas = const [];
  String _email = '';
  bool _professional = false;
  bool _loading = true;
  bool _failed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _headline, _bio]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final comunas = await widget.accounts.comunas();
      final account = await widget.accounts.load();
      if (!mounted) return;
      _comunas = comunas;
      _email = account.email;
      _name.text = account.fullName;
      _phone.text = account.phone;
      _comunaId = account.comunaId;
      final pro = account.professional;
      _professional = pro != null;
      _headline.text = pro?.headline ?? '';
      _bio.text = pro?.bio ?? '';
      _proComunaId = pro?.comunaId ?? account.comunaId;
      setState(() => _loading = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) showMessage(context, done);
    } on AccountError catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) showMessage(context, 'Sin conexión. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _savePersonal() async {
    if (!_personal.currentState!.validate()) return;
    await _run(
      () => widget.accounts.saveProfile(
        fullName: _name.text.trim(),
        phone: normalizePhone(_phone.text)!,
        comunaId: _comunaId,
      ),
      'Datos guardados',
    );
  }

  Future<void> _saveProfessional() async {
    if (!_pro.currentState!.validate()) return;
    await _run(
      () => widget.accounts.saveProfessional(ProfessionalData(
        headline: _headline.text.trim(),
        bio: _bio.text.trim(),
        comunaId: _proComunaId,
      )),
      'Perfil profesional guardado',
    );
  }

  Future<void> _signOut() async {
    await _run(widget.accounts.signOut, 'Sesión cerrada');
    if (mounted && !widget.accounts.signedIn) widget.onSignedOut();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final title = Theme.of(context).textTheme.titleLarge;
    final signOut = TextButton(
      onPressed: _busy ? null : _signOut,
      child: const Text('Cerrar sesión'),
    );
    if (_failed) {
      return Column(children: [
        const Text('No pudimos cargar tu perfil.'),
        TextButton(onPressed: _load, child: const Text('Reintentar')),
        signOut,
      ]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(_email),
        Text('Mis datos', style: title),
        Form(
          key: _personal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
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
              FilledButton(
                onPressed: _busy ? null : _savePersonal,
                child: const Text('Guardar mis datos'),
              ),
            ],
          ),
        ),
        const Divider(height: 32),
        Text('Modo profesional', style: title),
        if (!_professional)
          OutlinedButton(
            onPressed: () => setState(() => _professional = true),
            child: const Text('Quiero ofrecer servicios'),
          )
        else
          Form(
            key: _pro,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                const Text(
                  'Tu perfil se guarda, pero todavía no aparece en búsquedas. '
                  'La publicación de servicios llega en la próxima etapa.',
                ),
                TextFormField(
                  controller: _headline,
                  maxLength: 80,
                  decoration: const InputDecoration(
                    labelText: 'Oficio o especialidad',
                  ),
                  validator: (v) =>
                      (v ?? '').trim().length >= 3 ? null : 'Mínimo 3 letras',
                ),
                TextFormField(
                  controller: _bio,
                  maxLength: 2000,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(labelText: 'Describe tu experiencia'),
                ),
                ComunaField(
                  comunas: _comunas,
                  value: _proComunaId,
                  onChanged: (v) => _proComunaId = v,
                ),
                FilledButton(
                  onPressed: _busy ? null : _saveProfessional,
                  child: const Text('Guardar perfil profesional'),
                ),
              ],
            ),
          ),
        const Divider(height: 32),
        signOut,
      ],
    );
  }
}
