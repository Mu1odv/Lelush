import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lelush/main.dart';

Future<void> _openRegisterPage(WidgetTester tester) async {
  final Finder signupFinder = find.text('Ro\'yxatdan o\'ting');
  await tester.scrollUntilVisible(
    signupFinder,
    220,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(signupFinder);
  await tester.pumpAndSettle();
}

Future<void> _selectCity(WidgetTester tester, String city) async {
  final Finder cityDropdown = find
      .byType(DropdownButtonFormField<String>)
      .first;
  await tester.scrollUntilVisible(
    cityDropdown,
    180,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(cityDropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(city).last);
  await tester.pumpAndSettle();
}

Future<void> _selectSpeciality(WidgetTester tester, String speciality) async {
  final Finder dropdowns = find.byType(DropdownButtonFormField<String>);
  final Finder specialityDropdown = dropdowns.at(1);
  await tester.scrollUntilVisible(
    specialityDropdown,
    180,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(specialityDropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(speciality).last);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    MarketplaceStore.resetForTest();
  });

  testWidgets('Login sahifasi ko\'rinadi', (WidgetTester tester) async {
    await tester.pumpWidget(const LelushApp());
    await tester.pumpAndSettle();

    expect(find.text('Lelush'), findsOneWidget);
    expect(find.text('Telefon raqam'), findsOneWidget);
    expect(find.text('Parol'), findsOneWidget);
    expect(find.text('Kirish'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('WK'), findsNWidgets(2));
  });

  testWidgets('Professional tanlanganda qo\'shimcha maydonlar chiqadi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LelushApp());
    await tester.pumpAndSettle();

    await _openRegisterPage(tester);

    expect(find.text('Men ...'), findsOneWidget);
    expect(find.text('Ustaligingiz yo\'nalishi'), findsNothing);

    await tester.tap(find.text('Professional'));
    await tester.pumpAndSettle();

    expect(find.text('Ustaligingiz yo\'nalishi'), findsOneWidget);
    expect(find.text('Tajriba (yil)'), findsOneWidget);
    expect(find.text('Xizmat hududi'), findsOneWidget);
  });

  testWidgets('Client uchun alohida payload yuboriladi', (
    WidgetTester tester,
  ) async {
    RegisterApiService.reset();
    await tester.pumpWidget(const LelushApp());
    await tester.pumpAndSettle();
    await _openRegisterPage(tester);

    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ali');
    await tester.enterText(fields.at(1), 'Valiyev');
    await tester.enterText(fields.at(2), '+998 90 123 45 67');
    await tester.enterText(fields.at(3), '12345678');

    await _selectCity(tester, 'Toshkent');
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Hisob yaratish'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Hisob yaratish'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 850));

    final Map<String, dynamic>? payload = RegisterApiService.lastPayload;
    expect(payload, isNotNull);
    expect(payload!['role'], 'client');
    expect(payload['firstName'], 'Ali');
    expect(payload['phone'], '+998901234567');
    expect(payload['city'], 'Toshkent');
    expect(payload.containsKey('speciality'), isFalse);
  });

  testWidgets('Professional uchun qo\'shimcha payload yuboriladi', (
    WidgetTester tester,
  ) async {
    RegisterApiService.reset();
    await tester.pumpWidget(const LelushApp());
    await tester.pumpAndSettle();
    await _openRegisterPage(tester);

    await tester.tap(find.text('Professional'));
    await tester.pumpAndSettle();

    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Aziza');
    await tester.enterText(fields.at(1), 'Qodirova');
    await tester.enterText(fields.at(2), '+998 91 777 77 77');
    await tester.enterText(fields.at(3), 'strongPass1');
    await _selectSpeciality(tester, 'Elektr montaj');
    await tester.enterText(fields.at(4), '5');
    await tester.enterText(fields.at(5), 'Yakkasaroy, Chilonzor');
    await tester.enterText(
      fields.at(6),
      'Uy va ofis uchun elektr montaj xizmatlari.',
    );

    await _selectCity(tester, 'Samarqand');
    final Finder checkboxFinder = find.byType(Checkbox).first;
    await tester.scrollUntilVisible(
      checkboxFinder,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(checkboxFinder);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Usta sifatida ro\'yxatdan o\'tish'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Usta sifatida ro\'yxatdan o\'tish'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 850));

    final Map<String, dynamic>? payload = RegisterApiService.lastPayload;
    expect(payload, isNotNull);
    expect(payload!['role'], 'professional');
    expect(payload['speciality'], 'Elektr montaj');
    expect(payload['experienceYears'], 5);
    expect(payload['serviceArea'], 'Yakkasaroy, Chilonzor');
    expect(payload['city'], 'Samarqand');
  });
}
