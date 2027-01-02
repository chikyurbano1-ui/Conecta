import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'directory.dart';
import 'provider_types.dart';
import 'supabase_work_service.dart';
import 'work_service.dart';

class Comuna {
  const Comuna(this.id, this.name, [this.region = '']);
  final String region;
  final int id;
  final String name;
}

class ProfessionalData {
  const ProfessionalData({
    required this.headline,
    required this.bio,
    this.comunaId,
    this.type = ProviderType.independent,
    this.address,
    this.categoryId,
    this.published = false,
  });
  final int? categoryId;
  final bool published;
  final ProviderType type;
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
    this.documents = const {},
    this.username = '',
    this.isCompany = false,
  });

  /// Estado del último documento de cada tipo: pending, verified o rejected.
  final Map<String, String> documents;
  final String email;
  final String username;
  final bool isCompany;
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

class ManagedUser {
  const ManagedUser({
    required this.id,
    required this.name,
    this.email = '',
    this.username = '',
    this.phone = '',
    this.category = '',
    this.isAdmin = false,
    this.suspended = false,
    this.until,
    this.bookings = 0,
  });
  final String id, name, email, username, phone, category;
  final bool isAdmin, suspended;
  final DateTime? until;
  final int bookings;
}

class UserDocument {
  const UserDocument(this.title, this.status, this.path);
  final String title, status, path;
}

class Notice {
  const Notice(this.text, {this.read = false});
  final String text;
  final bool read;
}

class PendingDocument {
  const PendingDocument({
    required this.id,
    required this.title,
    required this.path,
    required this.person,
    required this.detail,
  });
  final String id;
  final String title;
  final String path;
  final String person;
  final String detail;
}

abstract interface class AccountService {
  WorkService get work;
  bool get signedIn;
  Future<List<Comuna>> comunas();

  /// Devuelve true si la sesión quedó iniciada; false si falta confirmar el correo.
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required int comunaId,
    required String username,
    required bool isCompany,
  });
  Future<bool> usernameAvailable(String username);
  Future<List<Category>> categories();

  /// Acepta correo o nombre de usuario.
  Future<void> signIn(String identifier, String password);
  Future<void> signOut();
  Future<Account> load();
  Future<void> saveProfile(
      {required String fullName, required String phone, int? comunaId, String username});
  Future<void> saveProfessional(ProfessionalData data);

  /// Devuelve false si la persona no eligió ninguna foto.
  Future<bool> pickAndUploadDocument(String kind, String title);

  Future<List<Notice>> notices();
  Future<void> markNoticesRead();

  /// Solo administradores. days: null reactiva, 0 suspende sin fecha.
  Future<List<ManagedUser>> users();
  Future<List<UserDocument>> userDocuments(String userId);
  Future<void> setSuspension(String userId, int? days);
  Future<void> deleteUser(String userId);

  Future<bool> isAdmin();
  Future<List<PendingDocument>> pendingDocuments();
  Future<String> documentUrl(String path);
  Future<void> reviewDocument(String id, bool approve, [String reason = '']);
}

class SupabaseAccountService implements AccountService {
  @override
  final WorkService work = SupabaseWorkService();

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
      throw AccountError(e.code == '23505'
          ? 'Ese nombre de usuario ya está ocupado.'
          : 'No se pudo guardar (${e.code}).');
    }
  }

  @override
  Future<List<Comuna>> comunas() => _guard(() async {
        final rows = await _db
            .from('comunas')
            .select('id, name, region')
            .eq('country_code', 'CL')
            .eq('is_active', true)
            .order('name', ascending: true);
        return [for (final r in rows) Comuna(r['id'] as int, r['name'] as String, r['region'] as String)];
      });

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required int comunaId,
    required String username,
    required bool isCompany,
  }) =>
      _guard(() async {
        final response = await _db.auth.signUp(
          email: email,
          password: password,
          data: {
            'full_name': fullName,
            'phone': phone,
            'comuna_id': comunaId,
            'username': username,
            'account_kind': isCompany ? 'company' : 'member',
          },
          emailRedirectTo: Uri.base.removeFragment().toString().split('?').first,
        );
        return response.session != null;
      });

  @override
  Future<void> signIn(String identifier, String password) => _guard(() async {
        if (identifier.contains('@')) {
          await _db.auth.signInWithPassword(email: identifier, password: password);
          return;
        }
        try {
          final response = await _db.functions
              .invoke('ingresar', body: {'username': identifier, 'password': password});
          final data = response.data as Map<String, dynamic>;
          await _db.auth.setSession(data['refresh_token'] as String);
        } on FunctionException catch (e) {
          throw AccountError(switch (e.status) {
            401 => 'Usuario o contraseña incorrectos.',
            429 => 'Demasiados intentos. Espera 15 minutos o entra con tu correo.',
            _ => 'No se pudo ingresar. Prueba con tu correo.',
          });
        }
      });

  @override
  Future<bool> usernameAvailable(String username) => _guard(
      () => _db.rpc<bool>('username_available', params: {'p_username': username}));

  @override
  Future<List<Category>> categories() => _guard(() async {
        final rows = await _db
            .from('categories')
            .select('id, name, keywords, requires_title')
            .eq('is_active', true)
            .order('sort_order', ascending: true);
        return [
          for (final r in rows)
            Category(r['id'] as int, r['name'] as String, r['keywords'] as String,
                r['requires_title'] as bool)
        ];
      });

  @override
  Future<void> signOut() => _guard(() => _db.auth.signOut());

  @override
  Future<Account> load() => _guard(() async {
        final id = _uid;
        final profile =
            await _db.from('profiles').select('full_name, comuna_id, username, account_kind').eq('id', id).single();
        final private =
            await _db.from('private_profiles').select('phone').eq('user_id', id).single();
        final pro = await _db
            .from('professional_profiles')
            .select(
                'headline, bio, comuna_id, provider_type, business_address, category_id, is_published')
            .eq('user_id', id)
            .maybeSingle();
        final rows = await _db
            .from('credentials')
            .select('kind, status')
            .eq('professional_id', id)
            .order('created_at', ascending: true);
        return Account(
          documents: {for (final r in rows) r['kind'] as String: r['status'] as String},
          email: _db.auth.currentUser?.email ?? '',
          fullName: profile['full_name'] as String,
          username: (profile['username'] as String?) ?? '',
          isCompany: profile['account_kind'] == 'company',
          phone: (private['phone'] as String?) ?? '',
          comunaId: profile['comuna_id'] as int?,
          professional: pro == null
              ? null
              : ProfessionalData(
                  headline: pro['headline'] as String,
                  bio: pro['bio'] as String,
                  comunaId: pro['comuna_id'] as int?,
                  type: ProviderType.values.byName(pro['provider_type'] as String),
                  address: pro['business_address'] as String?,
                  categoryId: pro['category_id'] as int?,
                  published: pro['is_published'] as bool,
                ),
        );
      });

  @override
  Future<void> saveProfile(
          {required String fullName,
          required String phone,
          int? comunaId,
          String username = ''}) =>
      _guard(() async {
        final id = _uid;
        await _db
            .from('profiles')
            .update({
          'full_name': fullName,
          'comuna_id': comunaId,
          if (username.isNotEmpty) 'username': username,
        }).eq('id', id);
        await _db.from('private_profiles').update({'phone': phone}).eq('user_id', id);
      });

  @override
  Future<void> saveProfessional(ProfessionalData data) => _guard(() async {
        final id = _uid;
        final values = {
          'headline': data.headline,
          'bio': data.bio,
          'comuna_id': data.comunaId,
          'category_id': data.categoryId,
          'is_published': data.published,
          'provider_type': data.type.name,
          'business_address': data.type == ProviderType.business ? data.address : null,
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
  Future<bool> pickAndUploadDocument(String kind, String title) => _guard(() async {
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
        final path = '$id/$kind-${DateTime.now().millisecondsSinceEpoch}.${jpeg ? 'jpg' : 'png'}';
        try {
          await _db.storage.from('credentials').uploadBinary(path, bytes,
              fileOptions: FileOptions(contentType: jpeg ? 'image/jpeg' : 'image/png'));
        } on StorageException {
          throw const AccountError('No se pudo subir la foto.');
        }
        await _db.from('credentials').insert({
          'professional_id': id,
          'title': title,
          'document_path': path,
          'kind': kind,
        });
        return true;
      });

  @override
  Future<List<Notice>> notices() => _guard(() async {
        final rows = await _db
            .from('notifications')
            .select('payload, read_at')
            .eq('user_id', _uid)
            .order('id')
            .limit(50);
        return [
          for (final r in rows)
            Notice((r['payload'] as Map<String, dynamic>)['text'] as String? ?? 'Aviso',
                read: r['read_at'] != null)
        ];
      });

  @override
  Future<void> markNoticesRead() => _guard(() => _db
      .from('notifications')
      .update({'read_at': DateTime.now().toUtc().toIso8601String()})
      .eq('user_id', _uid)
      .isFilter('read_at', null));

  /// Traduce el error de la base a un mensaje.
  Future<T> _admin<T>(Future<T> Function() action) => _guard(() async {
        try {
          return await action();
        } on PostgrestException catch (e) {
          throw AccountError('No se pudo: ${e.message}.');
        }
      });

  @override
  Future<List<ManagedUser>> users() => _admin(() async {
        final rows = await _db.rpc<List<dynamic>>('admin_users');
        return [
          for (final r in rows.cast<Map<String, dynamic>>())
            ManagedUser(
              id: r['id'] as String,
              name: r['name'] as String,
              email: (r['email'] as String?) ?? '',
              username: (r['username'] as String?) ?? '',
              phone: (r['phone'] as String?) ?? '',
              category: (r['category'] as String?) ?? '',
              isAdmin: r['is_admin'] as bool,
              suspended: r['suspended'] as bool,
              until: DateTime.tryParse((r['suspended_until'] as String?) ?? '')?.toLocal(),
              bookings: r['bookings'] as int,
            )
        ];
      });

  @override
  Future<List<UserDocument>> userDocuments(String userId) => _admin(() async {
        final rows = await _db
            .from('credentials')
            .select('title, status, document_path')
            .eq('professional_id', userId)
            .order('created_at', ascending: true);
        return [
          for (final r in rows)
            UserDocument(
                r['title'] as String, r['status'] as String, r['document_path'] as String)
        ];
      });

  @override
  Future<void> setSuspension(String userId, int? days) => _admin(() =>
      _db.rpc<void>('admin_set_suspension', params: {'p_user': userId, 'p_days': days}));

  @override
  Future<void> deleteUser(String userId) => _admin(() async {
        // Primero la base: si no lo permite, no se toca ningún archivo.
        await _db.rpc<void>('admin_delete_user', params: {'p_user': userId});
        for (final bucket in ['avatars', 'portfolio', 'credentials']) {
          final files = await _db.storage.from(bucket).list(path: userId);
          if (files.isNotEmpty) {
            await _db.storage.from(bucket).remove([for (final f in files) '$userId/${f.name}']);
          }
        }
      });

  @override
  Future<bool> isAdmin() => _guard(() async {
        final row =
            await _db.from('admins').select('user_id').eq('user_id', _uid).maybeSingle();
        return row != null;
      });

  @override
  Future<List<PendingDocument>> pendingDocuments() => _guard(() async {
        final docs = await _db
            .from('credentials')
            .select('id, title, document_path, professional_id')
            .eq('status', 'pending')
            .order('created_at', ascending: true);
        if (docs.isEmpty) return <PendingDocument>[];
        final ids = [for (final d in docs) d['professional_id'] as String];
        final people = await _db.from('profiles').select('id, full_name').inFilter('id', ids);
        final pros = await _db
            .from('professional_profiles')
            .select('user_id, headline, business_address')
            .inFilter('user_id', ids);
        final names = {for (final p in people) p['id']: p['full_name'] as String};
        final details = {
          for (final p in pros)
            p['user_id']: [p['headline'], p['business_address']].nonNulls.join(' · ')
        };
        return [
          for (final d in docs)
            PendingDocument(
              id: d['id'] as String,
              title: d['title'] as String,
              path: d['document_path'] as String,
              person: names[d['professional_id']] ?? '',
              detail: details[d['professional_id']] ?? '',
            )
        ];
      });

  @override
  Future<String> documentUrl(String path) async {
    try {
      return await _db.storage.from('credentials').createSignedUrl(path, 120);
    } on StorageException {
      throw const AccountError('No se pudo abrir el documento.');
    }
  }

  @override
  Future<void> reviewDocument(String id, bool approve, [String reason = '']) =>
      _guard(() => _db.rpc<void>('review_credential',
          params: {'p_id': id, 'p_approve': approve, 'p_reason': reason}));
}
