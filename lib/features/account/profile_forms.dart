import 'package:flutter/material.dart';

import '../../data/account_service.dart';
import '../../data/directory.dart';
import '../../data/provider_types.dart';
import '../work/photos_section.dart';
import '../work/services_section.dart';
import 'account_screen.dart';
import 'admin_screen.dart';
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
  final _bio = TextEditingController();
  final _username = TextEditingController();
  List<Category> _categories = const [];
  int? _categoryId;
  int? _savedCategory;
  bool _published = false;
  final _address = TextEditingController();
  ProviderType _type = ProviderType.independent;
  ProviderType? _savedType;
  Map<String, String> _documents = const {};
  bool _homeService = false;
  bool _admin = false;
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
    for (final c in [_name, _phone, _bio, _address, _username]) {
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
      final categories = await widget.accounts.categories();
      final account = await widget.accounts.load();
      final admin = await widget.accounts.isAdmin();
      if (!mounted) return;
      _admin = admin;
      _comunas = comunas;
      _categories = categories;
      _username.text = account.username;
      _email = account.email;
      _name.text = account.fullName;
      _phone.text = account.phone;
      _comunaId = account.comunaId;
      final pro = account.professional;
      _professional = pro != null || account.isCompany;
      _categoryId = pro?.categoryId;
      _published = pro?.published ?? false;
      _savedCategory = pro?.categoryId;
      _bio.text = pro?.bio ?? '';
      _proComunaId = pro?.comunaId ?? account.comunaId;
      _type = pro?.type ??
          (account.isCompany ? ProviderType.business : ProviderType.independent);
      _savedType = pro?.type;
      _homeService = pro?.type == ProviderType.independent;
      _address.text = pro?.address ?? '';
      _documents = account.documents;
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
        username: _username.text.trim().toLowerCase(),
      ),
      'Datos guardados',
    );
  }

  Future<void> _saveProfessional() async {
    if (!_pro.currentState!.validate()) return;
    if (_type == ProviderType.independent && !_homeService) {
      showMessage(context, 'Confirma que trabajas por tu cuenta y a domicilio.');
      return;
    }
    await _run(
      () async {
        await widget.accounts.saveProfessional(ProfessionalData(
          // El oficio es la categoría elegida.
          headline: _categories.firstWhere((c) => c.id == _categoryId).name,
          bio: _bio.text.trim(),
          comunaId: _proComunaId,
          type: _type,
          categoryId: _categoryId,
          published: _published,
          address: _type == ProviderType.business ? _address.text.trim() : null,
        ));
        // Releer: cambiar de dirección vuelve la foto a revisión.
        final account = await widget.accounts.load();
        if (mounted) {
          setState(() {
            _savedType = _type;
            _savedCategory = _categoryId;
            _documents = account.documents;
          });
        }
      },
      'Perfil profesional guardado',
    );
  }

  Future<void> _upload(String kind, String title) async {
    setState(() => _busy = true);
    try {
      if (await widget.accounts.pickAndUploadDocument(kind, title) && mounted) {
        setState(() => _documents = {..._documents, kind: 'pending'});
        showMessage(context, 'Enviado a revisión');
      }
    } on AccountError catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (_) {
      if (mounted) showMessage(context, 'No se pudo subir la foto.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Documentos según el tipo, más el título si la categoría lo exige.
  Map<String, String> get _required => {
        ..._type.documents,
        if (_categories.any((c) => c.id == _categoryId && c.requiresTitle))
          'certificate': 'Título profesional',
      };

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
        if (_admin)
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => AdminScreen(accounts: widget.accounts),
            )),
            child: const Text('Panel de administrador'),
          ),
        Text('Mis datos', style: title),
        Form(
          key: _personal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              TextFormField(
                controller: _username,
                autocorrect: false,
                decoration: const InputDecoration(labelText: 'Nombre de usuario'),
                validator: (v) => (v ?? '').trim().isEmpty ? null : validateUsername(v),
              ),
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
                  'Apareces en las búsquedas cuando activas la opción de abajo '
                  'y se aprueban tus documentos.',
                ),
                SegmentedButton<ProviderType>(
                  showSelectedIcon: false,
                  segments: [
                    for (final type in ProviderType.values)
                      ButtonSegment(value: type, label: Text(type.label)),
                  ],
                  selected: {_type},
                  onSelectionChanged: (v) => setState(() => _type = v.first),
                ),
                if (_type == ProviderType.independent)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _homeService,
                    onChanged: (v) => setState(() => _homeService = v ?? false),
                    title: const Text('Trabajo por mi cuenta y atiendo a domicilio'),
                  ),
                if (_type == ProviderType.business)
                  TextFormField(
                    controller: _address,
                    maxLength: 200,
                    decoration: const InputDecoration(
                      labelText: 'Dirección del local',
                      helperText: 'Se mostrará públicamente',
                    ),
                    validator: (v) =>
                        (v ?? '').trim().length >= 5 ? null : 'Escribe la dirección',
                  ),
                DropdownButtonFormField<int>(
                  initialValue: _categoryId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Categoría'),
                  items: [
                    for (final c in _categories)
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => setState(() => _categoryId = v),
                  validator: (v) => v == null ? 'Elige una categoría' : null,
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
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _published,
                  onChanged: (v) => setState(() => _published = v),
                  title: const Text('Aparecer en las búsquedas'),
                ),
                FilledButton(
                  onPressed: _busy ? null : _saveProfessional,
                  child: const Text('Guardar perfil profesional'),
                ),
                if (_savedType == _type && _savedCategory == _categoryId) ...[
                  if (_required.keys.every((k) => _documents[k] == 'verified'))
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.verified),
                      title: Text('Documentos verificados'),
                    )
                  else ...[
                    const Text('Cuenta sin verificar. Sube una foto de cada documento.'),
                    // Lo ya aprobado no se vuelve a mostrar.
                    for (final MapEntry(key: kind, value: title) in _required.entries)
                      if (_documents[kind] != 'verified') ...[
                        Text(
                          '$title: ${switch (_documents[kind]) {
                            'rejected' => 'rechazado, sube otro',
                            'pending' => 'en revisión',
                            _ => 'falta',
                          }}',
                          style: _documents[kind] == 'rejected'
                              ? TextStyle(color: Theme.of(context).colorScheme.error)
                              : null,
                        ),
                        OutlinedButton(
                          onPressed: _busy ? null : () => _upload(kind, title),
                          child: Text('Subir: $title'),
                        ),
                      ],
                    const Text('Solo tú y los administradores ven estas fotos.'),
                  ],
                ],
                if (_savedType != null) ...[
                  ServicesSection(work: widget.accounts.work),
                  PhotosSection(work: widget.accounts.work),
                ],
              ],
            ),
          ),
        const Divider(height: 32),
        signOut,
      ],
    );
  }
}
