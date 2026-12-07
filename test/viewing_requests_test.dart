import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_estate_app/models/viewing_request.dart';
import 'package:real_estate_app/screens/owner_home_page.dart';
import 'package:real_estate_app/screens/owner_viewing_requests_page.dart';
import 'package:real_estate_app/screens/property_details_page.dart';
import 'package:real_estate_app/services/sample_listings.dart';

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
  String ownerName = '',
  String ownerPhone = '',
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
  ownerName: ownerName,
  ownerPhone: ownerPhone,
  createdAt: createdAt ?? DateTime(2026, 12, 7, 12),
  seenAt: seen ? DateTime(2026, 12, 7, 13) : null,
);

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
  test('the stored request carries the owner name and phone', () {
    final parsed = ViewingRequest.fromData('abc', {
      'customerName': 'محمد',
      'customerPhone': '01012345678',
      'propertyId': 'p1',
      'propertyTitle': 'شقة',
      'requestedTime': '10:00 AM',
      'status': 'pending',
      'userId': 'tenant',
      'ownerId': 'owner',
      'ownerName': ' أحمد صاحب العقار ',
      'ownerPhone': '01234567890',
    });
    expect(parsed.ownerName, 'أحمد صاحب العقار');
    expect(parsed.ownerPhone, '01234567890');
  });
  test('requests created by a tenant start with no owner contact', () {
    final parsed = ViewingRequest.fromData('abc', {
      'propertyId': 'p1',
      'ownerId': 'owner',
    });
    expect(parsed.ownerName, isEmpty);
    expect(parsed.ownerPhone, isEmpty);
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

  testWidgets('owner requests screen hides the stored owner contact', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        OwnerViewingRequestsPage(
          ownerId: 'owner',
          stream: Stream.value([
            request(
              id: 'r1',
              ownerName: 'أحمد صاحب العقار',
              ownerPhone: '01234567890',
            ),
          ]),
          markSeen: (ids) async {},
          now: DateTime.now(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('صاحب العقار'), findsNothing);
    expect(find.text('01234567890'), findsNothing);
    expect(find.text('محمد أحمد'), findsOneWidget);
    expect(find.text('01012345678'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('owner app start stamps his name and phone on his requests', (
    tester,
  ) async {
    final stamped = <String>[];
    await tester.pumpWidget(
      host(
        OwnerHomePage(
          ownerId: 'owner',
          stream: Stream.value([listing()]),
          onSignOut: () {},
          onAdd: () {},
          stampContact: (ownerId) async {
            stamped.add(ownerId);
            return 1;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(stamped, ['owner']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('consumer property page shows no owner contact at all', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(PropertyDetailsPage(property: SampleListings.all.first)),
    );
    await tester.pumpAndSettle();
    expect(find.text('للتواصل مع صاحب العقار'), findsNothing);
    expect(find.textContaining('مفيش بيانات تواصل'), findsNothing);
    expect(find.textContaining('لسه مفيش بيانات تواصل'), findsNothing);
    expect(find.text('01234567890'), findsNothing);
    expect(find.byIcon(Icons.call_outlined), findsNothing);
  });
}
