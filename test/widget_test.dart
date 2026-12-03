import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder_device_demo/main.dart';

void main() {
  testWidgets('Halaman Device Demo tampil saat aplikasi dibuka',
      (WidgetTester tester) async {
    await tester.pumpWidget(const KosFinderDeviceApp());
    await tester.pumpAndSettle();

    expect(find.text('KosFinder · Device Demo'), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.text('Simpan Draft'), findsOneWidget);
  });
}
