import 'package:conecta/data/review_models.dart';
import 'package:conecta/data/account_service.dart';
import 'package:conecta/data/directory.dart';
import 'package:conecta/data/provider_types.dart';
import 'package:conecta/data/work_service.dart';
import 'package:conecta/features/account/validators.dart';
import 'package:conecta/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeWork implements WorkService {
  final sent = <String>[];
  final statuses = <String>[];
  @override
  String get myId => 'yo';
  @override
  Future<List<ServiceItem>> servicesOf(String id) async => const [];
  @override
  Future<void> addService(String title, int? price) async {}
  @override
  Future<void> removeService(String id) async {}
  @override
  Future<void> book(String serviceId, DateTime when, String note, String payment) async {}
  @override
  Future<List<Booking>> myBookings() async => [
        Booking(
            id: 'b1',
            status: 'pending',
            when: DateTime(2027, 1, 5, 10),
            service: 'Corte',
            otherId: 'otro',
            otherName: 'Cliente de Prueba',
            iAmClient: false,
            price: 12000)
      ];
  @override
  Future<void> changeStatus(String id, String status) async => statuses.add(status);
  @override
  Future<void> quote(String id, int amount) async {}
  @override
  Future<String> openChat(String otherId) async => 'c1';
  @override
  Future<List<ChatSummary>> myChats() async => const [];
  @override
  Stream<List<Message>> messages(String chatId) => Stream.value(const []);
  @override
  Future<void> send(String chatId, String body) async => sent.add(body);
  @override
  Future<void> report(String userId, String reason) async {}
  @override
  Future<void> block(String userId) async {}
  final support = <String>[];
  @override
  Future<List<Review>> reviewsOf(String professionalId) async =>
      const [Review('b1', 'c1', 'Ana', 5, 'Muy bien')];
  @override
  Future<Set<String>> reviewedBookings() async => {};
  @override
  Future<void> addReview(String bookingId, String professionalId, int rating, String comment) async {}
  @override
  Future<void> reportReview(Review review, String reason) async {}
  @override
  Future<String?> avatarOf(String userId) async => null;
  @override
  Future<List<Photo>> photosOf(String professionalId) async => const [];
  @override
  Future<void> uploadAvatar() async {}
  @override
  Future<void> addPhoto() async {}
  @override
  Future<void> removePhoto(String id) async {}
  @override
  Stream<List<Message>> supportMessages(String userId) => Stream.value(const []);
  @override
  Future<void> sendSupport(String userId, String body) async => support.add('$userId:$body');
  @override
  Future<List<ChatSummary>> supportThreads() async =>
      const [ChatSummary('u1', 'u1', 'Persona con dudas', 'Ayuda')];
}

class FakeAccounts implements AccountService {
  @override
  final FakeWork work = FakeWork();
  bool session = false;
  String? registeredPhone;
  String? registeredUsername;
  bool? registeredCompany;
  String? identifier;
  @override
  Future<bool> usernameAvailable(String username) async => true;
  @override
  Future<List<Category>> categories() async => const [Category(1, 'Electricidad', 'electricista')];
  ProfessionalData? savedProfessional;

  @override
  bool get signedIn => session;
  @override
  Future<List<Comuna>> comunas() async => const [Comuna(1, 'Peñalolén')];
  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required int comunaId,
    required String username,
    required bool isCompany,
  }) async {
    registeredUsername = username;
    registeredCompany = isCompany;
    registeredPhone = phone;
    return false;
  }

  @override
  Future<void> signIn(String id, String password) async {
    identifier = id;
    session = true;
  }

  @override
  Future<void> signOut() async => session = false;
  @override
  Future<Account> load() async => const Account(
      email: 'prueba@example.com', fullName: 'Persona de Prueba', phone: '+56912345678', comunaId: 1);
  @override
  Future<void> saveProfile(
      {required String fullName,
      required String phone,
      int? comunaId,
      String username = ''}) async {}
  @override
  Future<void> saveProfessional(ProfessionalData data) async => savedProfessional = data;
  @override
  Future<bool> pickAndUploadDocument(String kind, String title) async => true;
  final inbox = <Notice>[];
  @override
  Future<List<Notice>> notices() async => List.of(inbox);
  @override
  Future<void> markNoticesRead() async => inbox.clear();
  final managed = <ManagedUser>[const ManagedUser(id: 'u9', name: 'Cuenta de prueba')];
  final suspensions = <int?>[];
  @override
  Future<List<ManagedUser>> users() async => List.of(managed);
  @override
  Future<List<UserDocument>> userDocuments(String userId) async => const [];
  @override
  Future<void> setSuspension(String userId, int? days) async => suspensions.add(days);
  @override
  Future<void> deleteUser(String userId) async => managed.removeWhere((u) => u.id == userId);
  bool admin = false;
  final reviewed = <String>[];
  @override
  Future<bool> isAdmin() async => admin;
  @override
  Future<List<PendingDocument>> pendingDocuments() async => reviewed.isEmpty
      ? const [
          PendingDocument(
              id: 'd1', title: 'Patente municipal', path: 'x', person: 'Alguien', detail: 'Taller')
        ]
      : const [];
  @override
  Future<String> documentUrl(String path) async => '';
  @override
  Future<void> reviewDocument(String id, bool approve, [String reason = '']) async =>
      reviewed.add(id);
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<FakeAccounts> openAccount(WidgetTester tester) async {
  final accounts = FakeAccounts();
  await tester.pumpWidget(ConectaApp(loadCategories: () async => [], accounts: accounts));
  await tester.pumpAndSettle();
  await tapVisible(tester, find.text('Ya tengo cuenta'));
  return accounts;
}

void main() {
  test('normaliza teléfonos', () {
    expect(normalizePhone('9 1234 5678'), '+56912345678');
    expect(normalizePhone('+56 9 1234-5678'), '+56912345678');
    expect(normalizePhone('123'), isNull);
  });

  testWidgets('registro envía los datos y pide confirmar el correo', (tester) async {
    final accounts = FakeAccounts();
    await tester.pumpWidget(ConectaApp(loadCategories: () async => [], accounts: accounts));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Cuenta de empresa'));
    Finder field(String label) => find.widgetWithText(TextFormField, label);
    await tester.enterText(field('Nombre de usuario'), 'Mi.Local');
    await tester.enterText(field('Nombre de la empresa'), 'Persona de Prueba');
    await tester.enterText(field('Teléfono'), '912345678');
    await tester.enterText(field('Correo'), 'prueba@example.com');
    await tester.enterText(field('Contraseña'), 'clave-segura');
    await tapVisible(tester, find.byType(DropdownButtonFormField<int>));
    await tester.tap(find.text('Peñalolén').last);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Crear cuenta'));
    expect(accounts.registeredPhone, '+56912345678');
    expect(accounts.registeredUsername, 'mi.local');
    expect(accounts.registeredCompany, isTrue);
    expect(find.textContaining('Revisa tu correo'), findsOneWidget);
  });

  testWidgets('ingresa y activa el modo profesional', (tester) async {
    final accounts = await openAccount(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Usuario o correo'), 'mi.local');
    await tester.enterText(find.widgetWithText(TextFormField, 'Contraseña'), 'clave-segura');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Ingresar'));
    await tapVisible(tester, find.text('Quiero ofrecer servicios'));
    await tapVisible(tester, find.byType(CheckboxListTile));
    await tapVisible(tester, find.byType(DropdownButtonFormField<int>).at(1));
    await tester.tap(find.text('Electricidad').last);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Guardar perfil profesional'));
    expect(accounts.savedProfessional?.headline, 'Electricidad');
  });

  testWidgets('un negocio guarda la dirección y envía la foto', (tester) async {
    final accounts = await openAccount(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Usuario o correo'), 'mi.local');
    await tester.enterText(find.widgetWithText(TextFormField, 'Contraseña'), 'clave-segura');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Ingresar'));
    await tapVisible(tester, find.text('Quiero ofrecer servicios'));
    await tapVisible(tester, find.text('Con local'));
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Dirección del local'), 'Calle de Prueba 123');
    await tapVisible(tester, find.byType(DropdownButtonFormField<int>).at(1));
    await tester.tap(find.text('Electricidad').last);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Guardar perfil profesional'));
    expect(accounts.savedProfessional?.type, ProviderType.business);
    expect(accounts.savedProfessional?.address, 'Calle de Prueba 123');
    await tapVisible(tester, find.text('Subir: Patente municipal'));
    expect(find.text('Patente municipal: en revisión'), findsOneWidget);
  });

  testWidgets('un administrador aprueba un documento', (tester) async {
    final accounts = await openAccount(tester);
    accounts.admin = true;
    await tester.enterText(find.widgetWithText(TextFormField, 'Usuario o correo'), 'mi.local');
    await tester.enterText(find.widgetWithText(TextFormField, 'Contraseña'), 'clave-segura');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Ingresar'));
    await tapVisible(tester, find.text('Panel de administrador'));
    await tapVisible(tester, find.text('Aprobar'));
    expect(accounts.reviewed, ['d1']);
    expect(find.text('No hay nada por revisar.'), findsOneWidget);
  });

  testWidgets('el profesional acepta un trabajo y responde por chat', (tester) async {
    final accounts = FakeAccounts()..session = true;
    await tester.pumpWidget(ConectaApp(loadCategories: () async => [], accounts: accounts));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byTooltip('Mis contrataciones'));
    await tapVisible(tester, find.text('Aceptar'));
    expect(accounts.work.statuses, ['accepted']);
    await tapVisible(tester, find.text('Chat'));
    await tester.enterText(find.byType(TextField), 'Hola');
    await tapVisible(tester, find.byTooltip('Enviar'));
    expect(accounts.work.sent, ['Hola']);
  });

  testWidgets('soporte: la persona escribe y el administrador ve la bandeja', (tester) async {
    final accounts = FakeAccounts()..session = true;
    await tester.pumpWidget(ConectaApp(loadCategories: () async => [], accounts: accounts));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Ayuda y soporte'));
    // Un mensaje sugerido se escribe, pero no se envía solo.
    await tapVisible(tester, find.text('Tengo una duda sobre el pago.'));
    expect(accounts.work.support, isEmpty);
    await tester.enterText(find.byType(TextField), 'No puedo entrar');
    await tapVisible(tester, find.byTooltip('Enviar'));
    expect(accounts.work.support, ['yo:No puedo entrar']);
    await tester.pageBack();
    await tester.pumpAndSettle();
    accounts.admin = true;
    await tapVisible(tester, find.text('Ayuda y soporte'));
    expect(find.text('Persona con dudas'), findsOneWidget);
  });

  testWidgets('el administrador ve en el inicio las solicitudes pendientes', (tester) async {
    final accounts = FakeAccounts()
      ..session = true
      ..admin = true;
    await tester.pumpWidget(ConectaApp(loadCategories: () async => [], accounts: accounts));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Solicitudes por revisar (1)'));
    expect(find.text('Aprobar'), findsOneWidget);
  });

  testWidgets('el usuario ve el aviso de rechazo', (tester) async {
    final accounts = FakeAccounts()
      ..session = true
      ..inbox.add(const Notice('Rechazado: Patente municipal'));
    await tester.pumpWidget(ConectaApp(loadCategories: () async => [], accounts: accounts));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Avisos'));
    expect(find.text('Rechazado: Patente municipal'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1'), findsNothing);
  });

  testWidgets('el administrador suspende y elimina una cuenta', (tester) async {
    final accounts = FakeAccounts()
      ..session = true
      ..admin = true;
    await tester.pumpWidget(ConectaApp(loadCategories: () async => [], accounts: accounts));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Usuarios'));
    await tapVisible(tester, find.text('Cuenta de prueba'));
    await tapVisible(tester, find.text('Suspender'));
    await tester.enterText(find.byType(TextField), '7');
    await tapVisible(tester, find.text('Aceptar'));
    expect(accounts.suspensions, [7]);
    await tapVisible(tester, find.text('Cuenta de prueba'));
    await tapVisible(tester, find.text('Eliminar cuenta'));
    await tapVisible(tester, find.text('Sí, eliminar'));
    expect(accounts.managed, isEmpty);
  });
}
