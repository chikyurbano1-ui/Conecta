import 'review_models.dart';

class ServiceItem {
  const ServiceItem(this.id, this.title, this.price);
  final String id;
  final String title;
  final int? price;
}

/// Formas de pago que el cliente puede indicar; la app no cobra.
const paymentNames = {
  'mercado_pago': 'Mercado Pago',
  'banco_estado': 'BancoEstado',
  'tenpo': 'Tenpo',
  'cash': 'Efectivo',
};

class Booking {
  const Booking({
    required this.id,
    required this.status,
    required this.when,
    required this.service,
    required this.otherId,
    required this.otherName,
    required this.iAmClient,
    this.note = '',
    this.price,
    this.payment = 'cash',
  });
  final String payment;
  final String id;
  final String status;
  final DateTime when;
  final String service;
  final String otherId;
  final String otherName;
  final bool iAmClient;
  final String note;
  final int? price;
}

class ChatSummary {
  const ChatSummary(this.id, this.otherId, this.otherName, this.last);
  final String id;
  final String otherId;
  final String otherName;
  final String last;
}

class Message {
  const Message(this.senderId, this.body);
  final String senderId;
  final String body;
}

/// Servicios, contrataciones y chat de la persona con sesión iniciada.
abstract interface class WorkService {
  String get myId;
  Future<List<ServiceItem>> servicesOf(String professionalId);
  Future<void> addService(String title, int? price);
  Future<void> removeService(String id);
  Future<void> book(String serviceId, DateTime when, String note, String payment);
  Future<List<Booking>> myBookings();
  Future<void> changeStatus(String bookingId, String status);
  Future<void> quote(String bookingId, int amount);
  Future<String> openChat(String otherId);
  Future<List<ChatSummary>> myChats();
  Stream<List<Message>> messages(String chatId);
  Future<void> send(String chatId, String body);
  Future<void> report(String userId, String reason);
  Future<void> block(String userId);

  /// El hilo de soporte se identifica con el id de la persona que pide ayuda.
  Stream<List<Message>> supportMessages(String userId);
  Future<void> sendSupport(String userId, String body);
  Future<List<ChatSummary>> supportThreads();

  Future<List<Review>> reviewsOf(String professionalId);
  Future<Set<String>> reviewedBookings();
  Future<void> addReview(String bookingId, String professionalId, int rating, String comment);
  Future<void> reportReview(Review review, String reason);

  Future<String?> avatarOf(String userId);
  Future<List<Photo>> photosOf(String professionalId);
  Future<void> uploadAvatar();
  Future<void> addPhoto();
  Future<void> removePhoto(String id);
}

/// Pesos chilenos: 50000 -> $50.000
String money(int amount) =>
    '\$${amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.')}';
