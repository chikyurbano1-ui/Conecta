import 'package:supabase_flutter/supabase_flutter.dart';

import 'account_service.dart';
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
  Future<void> book(String serviceId, DateTime when, String note) => _guard(() => _db.rpc<dynamic>(
      'create_booking',
      params: {
        'p_service': serviceId,
        'p_scheduled_at': when.toUtc().toIso8601String(),
        'p_note': note,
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
}
