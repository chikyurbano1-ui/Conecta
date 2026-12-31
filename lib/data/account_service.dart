import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Comuna {
  const Comuna(this.id, this.name);
  final int id;
  final String name;
}

class ProfessionalData {
  const ProfessionalData({
    required this.headline,
    required this.bio,
    this.comunaId,
    this.isBusiness = false,
    this.address,
  });
  final bool isBusiness;
  final String? address;
  final String headline;
  final String bio;
  final int? comunaId;
}

class Account {
  const Account({
    required this.email,
    required this.fullName,
    required this.phone,
    this.comunaId,
    this.professional,
    this.localPhotoStatus,
  });

  /// null si no se ha subido; si no: pending, verified o rejected.
  final String? localPhotoStatus;
  final String email;
  final String fullName;
  final String phone;
  final int? comunaId;
  final ProfessionalData? professional;
}

/// Error con un mensaje que se puede mostrar a la persona.
class AccountError implements Exception {
  const AccountError(this.message);
  final String message;
}

abstract interface class AccountService {
  bool get signedIn;
  Future<List<Comuna>> comunas();

  /// Devuelve true si la sesión quedó iniciada; false si falta confirmar el correo.
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required int comunaId,
  });
  Future<void> signIn(String email, String password);
  Future<void> signOut();
  Future<Account> load();
  Future<void> saveProfile({required String fullName, required String phone, int? comunaId});
  Future<void> saveProfessional(ProfessionalData data);

  /// Devuelve false si la persona no eligió ninguna foto.
  Future<bool> pickAndUploadLocalPhoto();
}

class SupabaseAccountService implements AccountService {
  SupabaseClient get _db => Supabase.instance.client;

  String get _uid {
    final user = _db.auth.currentUser;
    if (user == null) throw const AccountError('Tu sesión terminó. Vuelve a ingresar.');
    return user.id;
  }

  @override
  bool get signedIn => _db.auth.currentSession != null;

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthException catch (e) {
      throw AccountError(switch (e.code) {
        'invalid_credentials' => 'Correo o contraseña incorrectos.',
        'email_not_confirmed' => 'Primero confirma tu correo con el enlace que te enviamos.',
        'over_email_send_rate_limit' => 'Se enviaron demasiados correos. Intenta en una hora.',
        'email_address_not_authorized' =>
          'El envío de correos de prueba aún no admite esta dirección.',
        'user_already_exists' => 'Ese correo ya tiene una cuenta.',
        'weak_password' => 'Elige una contraseña más segura.',
        _ => 'No se pudo completar (${e.code ?? e.statusCode}).',
      });
    } on PostgrestException catch (e) {
      throw AccountError('No se pudo guardar (${e.code}).');
    }
  }

  @override
  Future<List<Comuna>> comunas() => _guard(() async {
        final rows = await _db
            .from('comunas')
            .select('id, name')
            .eq('country_code', 'CL')
            .order('name', ascending: true);
        return [for (final r in rows) Comuna(r['id'] as int, r['name'] as String)];
      });

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required int comunaId,
  }) =>
      _guard(() async {
        final response = await _db.auth.signUp(
          email: email,
          password: password,
          data: {'full_name': fullName, 'phone': phone, 'comuna_id': comunaId},
          emailRedirectTo: Uri.base.removeFragment().toString().split('?').first,
        );
        return response.session != null;
      });

  @override
  Future<void> signIn(String email, String password) =>
      _guard(() => _db.auth.signInWithPassword(email: email, password: password));

  @override
  Future<void> signOut() => _guard(() => _db.auth.signOut());

  @override
  Future<Account> load() => _guard(() async {
        final id = _uid;
        final profile =
            await _db.from('profiles').select('full_name, comuna_id').eq('id', id).single();
        final private =
            await _db.from('private_profiles').select('phone').eq('user_id', id).single();
        final pro = await _db
            .from('professional_profiles')
            .select('headline, bio, comuna_id, provider_type, business_address')
            .eq('user_id', id)
            .maybeSingle();
        final photos = await _db
            .from('credentials')
            .select('status')
            .eq('professional_id', id)
            .eq('kind', 'local_photo')
            .order('created_at', ascending: false)
            .limit(1);
        return Account(
          localPhotoStatus: photos.isEmpty ? null : photos.first['status'] as String,
          email: _db.auth.currentUser?.email ?? '',
          fullName: profile['full_name'] as String,
          phone: (private['phone'] as String?) ?? '',
          comunaId: profile['comuna_id'] as int?,
          professional: pro == null
              ? null
              : ProfessionalData(
                  headline: pro['headline'] as String,
                  bio: pro['bio'] as String,
                  comunaId: pro['comuna_id'] as int?,
                  isBusiness: pro['provider_type'] == 'business',
                  address: pro['business_address'] as String?,
                ),
        );
      });

  @override
  Future<void> saveProfile({required String fullName, required String phone, int? comunaId}) =>
      _guard(() async {
        final id = _uid;
        await _db
            .from('profiles')
            .update({'full_name': fullName, 'comuna_id': comunaId}).eq('id', id);
        await _db.from('private_profiles').update({'phone': phone}).eq('user_id', id);
      });

  @override
  Future<void> saveProfessional(ProfessionalData data) => _guard(() async {
        final id = _uid;
        final values = {
          'headline': data.headline,
          'bio': data.bio,
          'comuna_id': data.comunaId,
          'provider_type': data.isBusiness ? 'business' : 'independent',
          'business_address': data.isBusiness ? data.address : null,
        };
        final existing = await _db
            .from('professional_profiles')
            .select('user_id')
            .eq('user_id', id)
            .maybeSingle();
        if (existing == null) {
          await _db.from('professional_profiles').insert({'user_id': id, ...values});
        } else {
          await _db.from('professional_profiles').update(values).eq('user_id', id);
        }
      });

  @override
  Future<bool> pickAndUploadLocalPhoto() => _guard(() async {
        final file = await ImagePicker()
            .pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 80);
        if (file == null) return false;
        final bytes = await file.readAsBytes();
        final jpeg = bytes.length > 2 && bytes[0] == 0xFF && bytes[1] == 0xD8;
        final png = bytes.length > 2 && bytes[0] == 0x89 && bytes[1] == 0x50;
        if (!jpeg && !png) throw const AccountError('Usa una foto JPG o PNG.');
        if (bytes.length > 5 * 1024 * 1024) {
          throw const AccountError('La foto pesa más de 5 MB.');
        }
        final id = _uid;
        final path = '$id/local-${DateTime.now().millisecondsSinceEpoch}.${jpeg ? 'jpg' : 'png'}';
        try {
          await _db.storage.from('credentials').uploadBinary(path, bytes,
              fileOptions: FileOptions(contentType: jpeg ? 'image/jpeg' : 'image/png'));
        } on StorageException {
          throw const AccountError('No se pudo subir la foto.');
        }
        await _db.from('credentials').insert({
          'professional_id': id,
          'title': 'Foto del local',
          'document_path': path,
          'kind': 'local_photo',
        });
        return true;
      });
}
