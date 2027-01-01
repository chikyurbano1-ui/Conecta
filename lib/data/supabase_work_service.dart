import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'account_service.dart';
import 'review_models.dart';
import 'work_service.dart';

class SupabaseWorkService implements WorkService {
  SupabaseClient get _db => Supabase.instance.client;

  @override
  String get myId => _db.auth.currentUser?.id ?? '';

  Future<T> _guard<T>(Future<T> Function() action) async {
    if (myId.isEmpty) throw const AccountError('Primero ingresa a tu cuenta.');
    try {
      return await action();
    } on PostgrestException catch (e) {
      // P0001: mensaje escrito en nuestras funciones de la base.
      throw AccountError(
          e.code == 'P0001' ? 'No se pudo: ${e.message}.' : 'No se pudo completar (${e.code}).');
    }
  }

  @override
  Future<List<ServiceItem>> servicesOf(String professionalId) async {
    final rows = await _db
        .from('services')
        .select('id, title, price_amount')
        .eq('professional_id', professionalId)
        .eq('is_active', true)
        .order('created_at', ascending: true);
    return [
      for (final r in rows)
        ServiceItem(r['id'] as String, r['title'] as String, r['price_amount'] as int?)
    ];
  }

  @override
  Future<void> addService(String title, int? price) => _guard(() async {
        final pro = await _db
            .from('professional_profiles')
            .select('category_id')
            .eq('user_id', myId)
            .single();
        await _db.from('services').insert({
          'professional_id': myId,
          'category_id': pro['category_id'],
          'title': title,
          'price_type': price == null ? 'quote' : 'fixed',
          'price_amount': price,
        });
      });

  @override
  Future<void> removeService(String id) =>
      _guard(() => _db.from('services').update({'is_active': false}).eq('id', id));

  @override
  Future<void> book(String serviceId, DateTime when, String note, String payment) => _guard(() => _db.rpc<dynamic>(
      'create_booking',
      params: {
        'p_service': serviceId,
        'p_scheduled_at': when.toUtc().toIso8601String(),
        'p_note': note,
        'p_payment': payment,
      }));

  @override
  Future<List<Booking>> myBookings() => _guard(() async {
        final rows = await _db.rpc<List<dynamic>>('my_bookings');
        return [
          for (final r in rows.cast<Map<String, dynamic>>())
            Booking(
              id: r['id'] as String,
              status: r['status'] as String,
              when: DateTime.parse(r['scheduled_at'] as String).toLocal(),
              note: (r['note'] as String?) ?? '',
              price: r['price_amount'] as int?,
              service: r['service'] as String,
              otherId: r['other_id'] as String,
              otherName: r['other_name'] as String,
              iAmClient: r['i_am_client'] as bool,
              payment: (r['payment_method'] as String?) ?? 'cash',
            )
        ];
      });

  @override
  Future<void> changeStatus(String bookingId, String status) => _guard(() => _db.rpc<dynamic>(
      'change_booking_status',
      params: {'p_booking': bookingId, 'p_new': status}));

  @override
  Future<void> quote(String bookingId, int amount) => _guard(() => _db.rpc<dynamic>(
      'quote_booking',
      params: {'p_booking': bookingId, 'p_amount': amount}));

  @override
  Future<String> openChat(String otherId) =>
      _guard(() => _db.rpc<String>('open_conversation', params: {'p_other': otherId}));

  @override
  Future<List<ChatSummary>> myChats() => _guard(() async {
        final rows = await _db.rpc<List<dynamic>>('my_conversations');
        return [
          for (final r in rows.cast<Map<String, dynamic>>())
            ChatSummary(r['id'] as String, r['other_id'] as String, r['other_name'] as String,
                (r['last_body'] as String?) ?? '')
        ];
      });

  @override
  Stream<List<Message>> messages(String chatId) => _db
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('conversation_id', chatId)
      .order('created_at', ascending: true)
      .map((rows) => [
            for (final r in rows)
              Message(r['sender_id'] as String, (r['body'] as String?) ?? '')
          ]);

  @override
  Future<void> send(String chatId, String body) => _guard(() => _db
      .from('messages')
      .insert({'conversation_id': chatId, 'sender_id': myId, 'body': body}));

  @override
  Future<void> report(String userId, String reason) => _guard(() => _db
      .from('reports')
      .insert({'reporter_id': myId, 'reported_user_id': userId, 'reason': reason}));

  @override
  Future<void> block(String userId) => _guard(
      () => _db.from('user_blocks').insert({'blocker_id': myId, 'blocked_id': userId}));

  @override
  Stream<List<Message>> supportMessages(String userId) => _db
      .from('support_messages')
      .stream(primaryKey: ['id'])
      .eq('user_id', userId)
      .order('created_at', ascending: true)
      .map((rows) =>
          [for (final r in rows) Message(r['sender_id'] as String, r['body'] as String)]);

  @override
  Future<void> sendSupport(String userId, String body) => _guard(() => _db
      .from('support_messages')
      .insert({'user_id': userId, 'sender_id': myId, 'body': body}));

  @override
  Future<List<ChatSummary>> supportThreads() => _guard(() async {
        final rows = await _db.rpc<List<dynamic>>('support_threads');
        return [
          for (final r in rows.cast<Map<String, dynamic>>())
            ChatSummary(
                r['user_id'] as String,
                r['user_id'] as String,
                r['name'] as String,
                '${r['waiting'] == true ? 'Sin responder: ' : ''}${r['last_body']}')
        ];
      });

  @override
  Future<List<Review>> reviewsOf(String professionalId) async {
    final rows = await _db
        .rpc<List<dynamic>>('provider_reviews', params: {'p_id': professionalId});
    return [
      for (final r in rows.cast<Map<String, dynamic>>())
        Review(r['booking_id'] as String, r['author_id'] as String, r['author'] as String,
            r['rating'] as int, r['comment'] as String)
    ];
  }

  @override
  Future<Set<String>> reviewedBookings() => _guard(() async {
        final rows = await _db.from('reviews').select('booking_id').eq('client_id', myId);
        return {for (final r in rows) r['booking_id'] as String};
      });

  @override
  Future<void> addReview(String bookingId, String professionalId, int rating, String comment) =>
      _guard(() => _db.from('reviews').insert({
            'booking_id': bookingId,
            'client_id': myId,
            'professional_id': professionalId,
            'rating': rating,
            'comment': comment,
          }));

  @override
  Future<void> reportReview(Review review, String reason) =>
      _guard(() => _db.from('reports').insert({
            'reporter_id': myId,
            'reported_user_id': review.authorId,
            'review_booking_id': review.bookingId,
            'reason': reason,
          }));

  @override
  Future<String?> avatarOf(String userId) async {
    final row =
        await _db.from('profiles').select('avatar_path').eq('id', userId).maybeSingle();
    final path = row?['avatar_path'] as String?;
    return path == null ? null : _db.storage.from('avatars').getPublicUrl(path);
  }

  @override
  Future<List<Photo>> photosOf(String professionalId) async {
    final rows = await _db
        .from('portfolio_photos')
        .select('id, path')
        .eq('professional_id', professionalId)
        .order('created_at', ascending: true);
    return [
      for (final r in rows)
        Photo(r['id'] as String, _db.storage.from('portfolio').getPublicUrl(r['path'] as String))
    ];
  }

  /// Devuelve la ruta subida, o null si la persona no eligió foto.
  Future<String?> _pickAndUpload(String bucket, double maxWidth, int maxMb) async {
    final file = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: maxWidth, imageQuality: 80);
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final jpeg = bytes.length > 2 && bytes[0] == 0xFF && bytes[1] == 0xD8;
    final png = bytes.length > 2 && bytes[0] == 0x89 && bytes[1] == 0x50;
    if (!jpeg && !png) throw const AccountError('Usa una foto JPG o PNG.');
    if (bytes.length > maxMb * 1024 * 1024) {
      throw AccountError('La foto pesa más de $maxMb MB.');
    }
    final path = '$myId/${DateTime.now().millisecondsSinceEpoch}.${jpeg ? 'jpg' : 'png'}';
    try {
      await _db.storage.from(bucket).uploadBinary(path, bytes,
          fileOptions: FileOptions(contentType: jpeg ? 'image/jpeg' : 'image/png'));
    } on StorageException {
      throw const AccountError('No se pudo subir la foto.');
    }
    return path;
  }

  @override
  Future<void> uploadAvatar() => _guard(() async {
        final path = await _pickAndUpload('avatars', 600, 2);
        if (path == null) return;
        await _db.from('profiles').update({'avatar_path': path}).eq('id', myId);
      });

  @override
  Future<void> addPhoto() => _guard(() async {
        if ((await photosOf(myId)).length >= 12) {
          throw const AccountError('Puedes tener hasta 12 fotos.');
        }
        final path = await _pickAndUpload('portfolio', 1600, 5);
        if (path == null) return;
        await _db.from('portfolio_photos').insert({'professional_id': myId, 'path': path});
      });

  @override
  Future<void> removePhoto(String id) => _guard(() async {
        final rows = await _db.from('portfolio_photos').delete().eq('id', id).select('path');
        if (rows.isNotEmpty) {
          await _db.storage.from('portfolio').remove([rows.first['path'] as String]);
        }
      });
}
