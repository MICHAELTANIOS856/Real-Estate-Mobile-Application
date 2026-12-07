import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_estate_app/models/viewing_request.dart';
import 'package:real_estate_app/screens/owner_home_page.dart';
import 'package:real_estate_app/screens/owner_viewing_requests_page.dart';
import 'package:real_estate_app/services/owner_contacts.dart';
import 'package:real_estate_app/widgets/owner_contact_card.dart';

import 'renewal_test.dart' show listing;

Widget host(Widget page) => MaterialApp(
  builder: (context, child) =>
      Directionality(textDirection: TextDirection.rtl, child: child!),
  home: page,
);

ViewingRequest request({
  String id = 'r1',
  String name = 'محمد أحمد',
  String phone = '01012345678',
  String title = 'شقة في التجمع',
  bool seen = false,
  DateTime? createdAt,
}) => ViewingRequest(
  id: id,
  customerName: name,
  customerPhone: phone,
  propertyId: 'property-1',
  propertyTitle: title,
  location: 'التجمع الخامس',
  governorate: 'القاهرة',
  requestedDate: DateTime(2026, 12, 9),
  requestedTime: '5:30 PM',
  status: 'pending',
  userId: 'tenant',
  ownerId: 'owner',
  createdAt: createdAt ?? DateTime(2026, 12, 7, 12),
  seenAt: seen ? DateTime(2026, 12, 7, 13) : null,
);

Future<OwnerContact?> _neverCalled(String ownerId) async => null;

void main() {
  test('request parsing keeps tenant, listing and seen state', () {
    final parsed = ViewingRequest.fromData('abc', {
      'customerName': ' سارة ',
      'customerPhone': '01112345678',
      'propertyId': 'p1',
      'propertyTitle': 'فيلا',
      'location': 'العجمي',
      'governorate': 'الإسكندرية',
      'requestedTime': '10:00 AM',
      'status': 'pending',
      'userId': 'tenant',
      'ownerId': 'owner',
    });
    expect(parsed.id, 'abc');
    expect(parsed.customerName, 'سارة');
    expect(parsed.customerPhone, '01112345678');
    expect(parsed.propertyTitle, 'فيلا');
    expect(parsed.isNew, isTrue);
    expect(parsed.requestedLabel, '10:00 AM');
    expect(parsed.isSampleRequest, isFalse);
  });
  test('sample requests are recognised and never carry an owner', () {
    final parsed = ViewingRequest.fromData('s1', {
      'propertyId': 'sample_rent',
      'isSample': true,
      'ownerId': null,
    });
    expect(parsed.isSampleRequest, isTrue);
    expect(parsed.ownerId, isNull);
  });
  test('arrival text is short Arabic', () {
    final now = DateTime(2026, 12, 7, 12);
    expect(
      ViewingRequest.relativeArrival(
        DateTime(2026, 12, 7, 11, 59, 30),
        now: now,
      ),
      'الآن',
    );
    expect(
      ViewingRequest.relativeArrival(DateTime(2026, 12, 7, 11, 20), now: now),
      'منذ 40 دقيقة',
    );
    expect(
      ViewingRequest.relativeArrival(DateTime(2026, 12, 7, 7), now: now),
      'منذ 5 ساعة',
    );
    expect(
      ViewingRequest.relativeArrival(DateTime(2026, 12, 6, 12), now: now),
      'منذ يوم',
    );
    expect(ViewingRequest.relativeArrival(null), '');
  });

  testWidgets('owner requests screen lists tenant details and marks new ones', (
    tester,
  ) async {
    final marked = <String>[];
    await tester.pumpWidget(
      host(
        OwnerViewingRequestsPage(
          ownerId: 'owner',
          stream: Stream.value([
            request(id: 'r1', name: 'محمد أحمد', createdAt: DateTime.now()),
            request(id: 'r2', name: 'سارة علي', seen: true, title: 'فيلا'),
          ]),
          markSeen: (ids) async => marked.addAll(ids),
          now: DateTime.now(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('محمد أحمد'), findsOneWidget);
    expect(find.text('سارة علي'), findsOneWidget);
    expect(find.text('01012345678'), findsNWidgets(2));
    expect(find.text('شقة في التجمع'), findsOneWidget);
    expect(find.text('9/12/2026 - 5:30 PM'), findsNWidgets(2));
    expect(find.text('جديد'), findsOneWidget);
    expect(find.text('2 طلب معاينة'), findsOneWidget);
    expect(find.text('منهم 1 طلب جديد'), findsOneWidget);
    expect(marked, ['r1']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('owner requests screen explains an empty inbox', (tester) async {
    await tester.pumpWidget(
      host(
        OwnerViewingRequestsPage(
          ownerId: 'owner',
          stream: Stream.value(const <ViewingRequest>[]),
          markSeen: (ids) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('لا توجد طلبات معاينة بعد'), findsOneWidget);
  });

  testWidgets('owner home shows the unseen request count', (tester) async {
    await tester.pumpWidget(
      host(
        OwnerHomePage(
          ownerId: 'owner',
          stream: Stream.value([listing()]),
          requestsStream: Stream.value(3),
          onSignOut: () {},
          onAdd: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.event_available_outlined), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('عندك 3 طلبات معاينة جديدة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tenant sees the owner name and phone', (tester) async {
    await tester.pumpWidget(
      host(
        Scaffold(
          body: OwnerContactCard(
            ownerId: 'owner',
            fetch: (_) async => const OwnerContact(
              name: 'أحمد صاحب العقار',
              phone: '01234567890',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('للتواصل مع صاحب العقار'), findsOneWidget);
    expect(find.text('أحمد صاحب العقار'), findsOneWidget);
    expect(find.text('01234567890'), findsOneWidget);
  });

  testWidgets('sample listings show no owner contact block', (tester) async {
    await tester.pumpWidget(
      host(
        const Scaffold(
          body: OwnerContactCard(ownerId: null, fetch: _neverCalled),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('للتواصل مع صاحب العقار'), findsNothing);
    expect(find.textContaining('مفيش بيانات تواصل'), findsNothing);
  });

  testWidgets('missing owner contact shows a neutral note', (tester) async {
    await tester.pumpWidget(
      host(
        Scaffold(
          body: OwnerContactCard(ownerId: 'owner', fetch: (_) async => null),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('لسه مفيش بيانات تواصل'), findsOneWidget);
  });
}
