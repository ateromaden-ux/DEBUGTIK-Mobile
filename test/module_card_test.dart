import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/models/learning_module.dart';
import 'package:mobile_project/widgets/module_card.dart';

void main() {
  testWidgets('module card does not show estimated minutes', (tester) async {
    final module = LearningModule.fromJson({
      'id': 1,
      'id_materi': 'MOD-001',
      'kategori': 'HTML Dasar',
      'judul': 'Materi HTML',
      'deskripsi': 'Belajar struktur HTML.',
      'estimasi_waktu': 0,
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: ModuleCard(module: module)),
        ),
      ),
    );

    expect(find.text('0 mnt'), findsNothing);
  });
}
