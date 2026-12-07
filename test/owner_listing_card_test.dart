import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_estate_app/models/property.dart';
import 'package:real_estate_app/screens/owner_home_page.dart';
import 'package:real_estate_app/widgets/app_header.dart';
import 'package:real_estate_app/widgets/property_card.dart';

import 'renewal_test.dart' show listing;

Widget host(Widget page) => MaterialApp(
  builder: (context, child) =>
      Directionality(textDirection: TextDirection.rtl, child: child!),
  home: page,
);

void main() {
  testWidgets('owner listings render the shared consumer listing card', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        OwnerHomePage(
          ownerId: 'owner',
          stream: Stream.value([listing()]),
          requestsStream: Stream.value(0),
          onSignOut: () {},
          onAdd: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PropertyCard), findsOneWidget);
    // The same card the consumer feed draws.
    expect(find.text('owner property'), findsOneWidget);
    expect(find.text('الأقصر، الأقصر'), findsOneWidget);
    expect(find.text('للإيجار'), findsOneWidget);
    expect(find.text('متاح'), findsOneWidget);
    expect(find.text('تاريخ النشر: 1/11/2026'), findsOneWidget);
    expect(find.text('5,000 ج.م / شهر'), findsOneWidget);
    // Owner-only details sit inside that same card.
    expect(find.text('العقار ما زال متاحًا، تجديد 7 أيام'), findsOneWidget);
    // No plainer list tile and no material app bar on the owner side.
    expect(find.byType(ListTile), findsNothing);
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('عقاراتي'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('owner header is the shared one and signs out from the profile', (
    tester,
  ) async {
    var signedOut = false;
    await tester.pumpWidget(
      host(
        OwnerHomePage(
          ownerId: 'owner',
          stream: Stream.value([listing()]),
          requestsStream: Stream.value(0),
          onSignOut: () => signedOut = true,
          onAdd: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Same header row the consumer home draws.
    expect(find.byType(AppHeader), findsOneWidget);
    // Profile icon, not the old window-like sign-out element.
    expect(find.byIcon(Icons.account_circle_rounded), findsOneWidget);
    expect(find.byIcon(Icons.logout_rounded), findsNothing);
    expect(find.byIcon(Icons.logout), findsNothing);
    await tester.tap(find.byIcon(Icons.account_circle_rounded));
    await tester.pumpAndSettle();
    expect(find.text('تسجيل الخروج'), findsOneWidget);
    await tester.tap(find.text('تسجيل الخروج'));
    await tester.pumpAndSettle();
    expect(signedOut, isTrue);
    expect(find.text('تسجيل الخروج'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the card fits a large price and three specs at phone width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final sample = listing();
    final big = Property(
      id: 'big',
      title: sample.title,
      type: sample.type,
      location: sample.location,
      governorate: sample.governorate,
      mode: ListingMode.rent,
      price: 10000000,
      bedrooms: 12,
      bathrooms: 15,
      area: 1500,
      imageUrl: '',
      lastConfirmed: '',
      ownerId: 'owner',
      createdAt: DateTime(2026, 11, 1),
      lastConfirmedAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(days: 7)),
    );
    await tester.pumpWidget(
      host(
        Scaffold(
          body: SingleChildScrollView(child: PropertyCard(property: big)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('10,000,000 ج.م / شهر'), findsOneWidget);
    expect(find.text('1500 م²'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
  });

  testWidgets('the card hides the favourite button for the owner', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(Scaffold(body: PropertyCard(property: listing()))),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_border_rounded), findsNothing);
    expect(find.text('للإيجار'), findsOneWidget);
  });

  testWidgets('the consumer card keeps its favourite button', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      host(
        Scaffold(
          body: PropertyCard(
            property: listing(),
            onToggleFavorite: () => tapped = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.favorite_border_rounded));
    expect(tapped, isTrue);
  });
}
