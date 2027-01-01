// ignore_for_file: deprecated_member_use
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:two_w/core/hive/local_cache.dart';
import 'package:two_w/core/network/functions_client.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/notifications/models/app_notification.dart';
import 'package:two_w/features/notifications/repositories/notifications_repository_impl.dart';
import 'package:two_w/features/notifications/services/push_service.dart';
import 'package:two_w/features/notifications/view/notifications_view.dart';
import 'package:two_w/features/notifications/view_model/notifications_view_model.dart';

import '../../support/fake_notifications_repository.dart';
import '../../support/pay_test_app.dart';

class _MockCache extends Mock implements LocalCache {}

class _MockFirestore extends Mock implements FirebaseFirestore {}

class _MockFunctions extends Mock implements FunctionsClient {}

class _MockMessaging extends Mock implements FirebaseMessaging {}

final _now = DateTime.utc(2026, 12, 21, 12);

AppNotification note(
  String id,
  DateTime at, {
  bool read = false,
  NotificationKind kind = NotificationKind.cashReceived,
  String title = 'Cash reçu + 5 000 FCFA',
  String body = 'Paiement de Kofi Mensah',
}) => AppNotification(
  id: id,
  kind: kind,
  title: title,
  body: body,
  read: read,
  createdAt: at,
);

void main() {
  group('AppNotification', () {
    test('lit un document Firestore', () {
      final n = AppNotification.fromFirestore('n1', {
        'type': 'cash_received',
        'title': 'Cash reçu + 5 000 FCFA',
        'body': 'Paiement de Kofi',
        'read': false,
        'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 21, 10, 42)),
      })!;

      expect(n.kind, NotificationKind.cashReceived);
      expect(n.read, isFalse);
      expect(n.createdAt, DateTime.utc(2026, 12, 21, 10, 42));
    });

    test('types connus, inconnu, et document incomplet', () {
      expect(NotificationKind.fromApi('topup'), NotificationKind.topUp);
      expect(
        NotificationKind.fromApi('merchant_validated'),
        NotificationKind.merchantValidated,
      );
      expect(
        NotificationKind.fromApi('merchant_rejected'),
        NotificationKind.merchantRejected,
      );
      expect(NotificationKind.fromApi('autre'), NotificationKind.other);
      expect(AppNotification.fromFirestore('x', {'title': 'a'}), isNull);
    });

    test('JSON du cache et asRead', () {
      final n = note('a', _now);
      expect(AppNotification.fromJson(n.toJson()), n);
      expect(n.asRead().read, isTrue);
      expect(AppNotification.fromJson({}).kind, NotificationKind.other);
    });
  });

  group('NotificationsRepositoryImpl', () {
    late FakeFirebaseFirestore firestore;
    late MockFirebaseAuth auth;
    late _MockCache cache;

    setUp(() async {
      firestore = FakeFirebaseFirestore();
      auth = MockFirebaseAuth(mockUser: MockUser(uid: 'u1'));
      await auth.signInWithCustomToken('x');
      cache = _MockCache();
      when(() => cache.putJson(any(), any(), any())).thenAnswer((_) async {});
      when(() => cache.getMapList(any(), any())).thenReturn(null);
    });

    Future<void> add(String id, String uid, DateTime at, {bool read = false}) =>
        firestore.collection('notifications').doc(id).set({
          'uid': uid,
          'type': 'cash_received',
          'title': 'Cash reçu $id',
          'body': '',
          'read': read,
          'createdAt': Timestamp.fromDate(at),
        });

    NotificationsRepositoryImpl build([FirebaseFirestore? store]) =>
        NotificationsRepositoryImpl(
          auth: auth,
          firestore: store ?? firestore,
          cache: cache,
        );

    test('mes notifications seulement, plus récentes d\'abord', () async {
      await add('old', 'u1', DateTime.utc(2026, 12, 1));
      await add('new', 'u1', DateTime.utc(2026, 12, 20));
      await add('other', 'autre', DateTime.utc(2026, 12, 21));

      final items = (await build().load()).getOrElse(() => []);

      expect(items.map((n) => n.id), ['new', 'old']);
      verify(() => cache.putJson('u1', 'notifications', any())).called(1);
    });

    test('hors ligne : cache, sinon erreur', () async {
      final failing = _MockFirestore();
      when(() => failing.collection('notifications')).thenThrow(Exception('x'));
      expect((await build(failing).load()).isLeft(), isTrue);

      final cached = note('c', DateTime.utc(2026, 12, 1));
      when(
        () => cache.getMapList('u1', 'notifications'),
      ).thenReturn(CachedValue([cached.toJson()], DateTime.utc(2026)));
      expect((await build(failing).load()).getOrElse(() => []), [cached]);
    });

    test('markRead passe les notifications à « lu »', () async {
      await add('a', 'u1', DateTime.utc(2026, 12, 1));
      await add('b', 'u1', DateTime.utc(2026, 12, 2));

      final result = await build().markRead(['a']);

      expect(result.isRight(), isTrue);
      final a = await firestore.collection('notifications').doc('a').get();
      final b = await firestore.collection('notifications').doc('b').get();
      expect(a.data()!['read'], isTrue);
      expect(b.data()!['read'], isFalse);
    });

    test(
      'markRead sans identifiant ne fait rien, sans session : erreur',
      () async {
        expect((await build().markRead([])).isRight(), isTrue);

        await auth.signOut();
        expect((await build().markRead(['a'])).isLeft(), isTrue);
        expect((await build().load()).isLeft(), isTrue);
      },
    );

    test('markRead en échec : erreur réseau', () async {
      final failing = _MockFirestore();
      when(() => failing.batch()).thenThrow(Exception('hors ligne'));

      expect((await build(failing).markRead(['a'])).isLeft(), isTrue);
    });
  });

  group('NotificationsViewModel', () {
    late FakeNotificationsRepository repo;
    setUp(() {
      repo = FakeNotificationsRepository()
        ..items = [
          note('a', DateTime.utc(2026, 12, 21, 10, 42)),
          note('b', DateTime.utc(2026, 12, 21, 10, 15)),
          note(
            'c',
            DateTime.utc(2026, 12, 20, 9),
            read: true,
            kind: NotificationKind.merchantValidated,
          ),
        ];
    });

    NotificationsViewModel build() =>
        NotificationsViewModel(repository: repo, clock: () => _now);

    test('groupes par jour et compteur de non lues', () async {
      final vm = build();
      await vm.load();

      expect(vm.groups.map((g) => g.title), ["AUJOURD'HUI", 'HIER']);
      expect(vm.unreadCount, 2);
    });

    test('ouvrir marque lu, une seule fois', () async {
      final vm = build();
      await vm.load();

      await vm.open(repo.items[0]);
      await vm.open(repo.items[0].asRead());

      expect(repo.marked, [
        ['a'],
      ]);
      expect(vm.unreadCount, 1);
    });

    test('tout marquer comme lu', () async {
      final vm = build();
      await vm.load();

      await vm.markAllRead();
      await vm.markAllRead();

      expect(repo.marked, [
        ['a', 'b'],
      ]);
      expect(vm.unreadCount, 0);
    });

    test('pas de réseau : la notification reste non lue', () async {
      repo.markFailure = NetworkError.unavailable();
      final vm = build();
      await vm.load();

      await vm.markAllRead();

      expect(vm.unreadCount, 2);
    });

    test('vide, et erreur', () async {
      repo.items = [];
      final vm = build();
      await vm.load();
      expect(vm.isEmpty, isTrue);

      repo.loadFailure = NetworkError.unavailable();
      final vm2 = build();
      await vm2.load();
      expect(vm2.hasFailed, isTrue);
    });
  });

  group('Écran 26 · Notifications', () {
    late FakeNotificationsRepository repo;
    setUp(() {
      repo = FakeNotificationsRepository()
        ..items = [
          note(
            'a',
            DateTime.utc(2026, 12, 21, 10, 42),
            body: 'Kofi Mensah vous a payé',
          ),
          note(
            'c',
            DateTime.utc(2026, 12, 20, 9),
            read: true,
            kind: NotificationKind.merchantValidated,
            title: 'Compte marchand activé',
            body: 'Votre ID : 2W-WW001',
          ),
        ];
    });

    Future<void> show(WidgetTester tester, {Size? size}) => pumpPayApp(
      tester,
      NotificationsView(
        viewModel: NotificationsViewModel(repository: repo, clock: () => _now),
      ),
      size: size ?? const Size(480, 1200),
    );

    testWidgets('groupes, titres et heures', (tester) async {
      await show(tester);

      expect(find.text("AUJOURD'HUI"), findsOneWidget);
      expect(find.text('HIER'), findsOneWidget);
      expect(find.text('Cash reçu + 5 000 FCFA'), findsOneWidget);
      expect(find.text('Kofi Mensah vous a payé · 10:42'), findsOneWidget);
      expect(find.text('Compte marchand activé'), findsOneWidget);
    });

    testWidgets('toucher une non lue la marque lue', (tester) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('notification_a')));
      await tester.pumpAndSettle();

      expect(repo.marked, [
        ['a'],
      ]);
    });

    testWidgets('✓✓ marque tout lu puis se désactive', (tester) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('mark_all_read')));
      await tester.pumpAndSettle();

      expect(repo.marked, [
        ['a'],
      ]);
      final button = tester.widget<IconButton>(
        find.byKey(const ValueKey('mark_all_read')),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('aucune notification : message', (tester) async {
      repo.items = [];
      await show(tester);

      expect(find.byKey(const ValueKey('notifications_empty')), findsOneWidget);
    });

    testWidgets('sans réseau ni cache : message d\'erreur', (tester) async {
      repo.loadFailure = NetworkError.unavailable();
      await show(tester);

      expect(find.byKey(const ValueKey('notifications_error')), findsOneWidget);
    });

    testWidgets('320 px avec textes longs : aucun débordement', (tester) async {
      repo.items = [
        note(
          'a',
          _now,
          title: 'Un titre de notification vraiment très très très long',
          body:
              'Un texte encore plus long pour vérifier le retour à la ligne sans débordement',
        ),
      ];
      await show(tester, size: const Size(480, 854));

      expect(tester.takeException(), isNull);
    });
  });

  group('FirebasePushService', () {
    late _MockFunctions functions;
    late _MockMessaging messaging;

    setUp(() {
      functions = _MockFunctions();
      messaging = _MockMessaging();
      when(
        () => messaging.onTokenRefresh,
      ).thenAnswer((_) => const Stream.empty());
    });

    NotificationSettings settings(AuthorizationStatus status) =>
        NotificationSettings(
          alert: AppleNotificationSetting.enabled,
          announcement: AppleNotificationSetting.notSupported,
          authorizationStatus: status,
          badge: AppleNotificationSetting.enabled,
          carPlay: AppleNotificationSetting.notSupported,
          lockScreen: AppleNotificationSetting.enabled,
          notificationCenter: AppleNotificationSetting.enabled,
          showPreviews: AppleShowPreviewSetting.always,
          timeSensitive: AppleNotificationSetting.notSupported,
          criticalAlert: AppleNotificationSetting.notSupported,
          sound: AppleNotificationSetting.enabled,
          providesAppNotificationSettings:
              AppleNotificationSetting.notSupported,
        );

    test('envoie le jeton à l\'API, une seule fois', () async {
      when(
        () => messaging.requestPermission(),
      ).thenAnswer((_) async => settings(AuthorizationStatus.authorized));
      when(
        () => messaging.getToken(),
      ).thenAnswer((_) async => 'token-abcdefghijklmnopqrstuvwxyz');
      when(
        () => functions.call('registerDevice', any()),
      ).thenAnswer((_) async => const Right({'ok': true}));
      final service = FirebasePushService(
        functions: functions,
        messaging: messaging,
      );

      await service.register();
      await service.register();

      verify(
        () => functions.call('registerDevice', {
          'token': 'token-abcdefghijklmnopqrstuvwxyz',
        }),
      ).called(1);
    });

    test('autorisation refusée : rien n\'est envoyé', () async {
      when(
        () => messaging.requestPermission(),
      ).thenAnswer((_) async => settings(AuthorizationStatus.denied));
      final service = FirebasePushService(
        functions: functions,
        messaging: messaging,
      );

      await service.register();

      verifyNever(() => functions.call(any(), any()));
    });

    test('Firebase indisponible : aucune erreur, l\'app continue', () async {
      when(
        () => messaging.requestPermission(),
      ).thenThrow(Exception('pas de Play Services'));
      final service = FirebasePushService(
        functions: functions,
        messaging: messaging,
      );

      await expectLater(service.register(), completes);
    });

    test('l\'API refuse : on pourra réessayer', () async {
      when(
        () => messaging.requestPermission(),
      ).thenAnswer((_) async => settings(AuthorizationStatus.authorized));
      when(
        () => messaging.getToken(),
      ).thenAnswer((_) async => 'token-abcdefghijklmnopqrstuvwxyz');
      when(() => functions.call('registerDevice', any())).thenAnswer(
        (_) async =>
            const Left(NetworkError(id: 'token_invalid', message: 'x')),
      );
      final service = FirebasePushService(
        functions: functions,
        messaging: messaging,
      );

      await service.register();
      await service.register();

      verify(() => functions.call('registerDevice', any())).called(2);
    });
  });
}
