import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:dokumentasi_lapangan/providers/dokumentasi_provider.dart';
import 'package:dokumentasi_lapangan/screens/galeri_screen.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('Galeri menampilkan EmptyState saat belum ada foto',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => DokumentasiProvider(),
        child: const MaterialApp(home: GaleriScreen()),
      ),
    );

    expect(find.text('Belum ada foto dokumentasi'), findsOneWidget);
  });
}
