import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/models/learning_module.dart';
import 'package:mobile_project/models/quiz.dart';
import 'package:mobile_project/widgets/module_card.dart';
import 'package:mobile_project/widgets/quiz/quiz_module_card.dart';

void main() {
  testWidgets('compact learning cards fit a two-column narrow grid', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var moduleOpened = false;
    var quizOpened = false;
    final module = LearningModule.fromJson({
      'id': 1,
      'id_materi': 'MOD-001',
      'kategori': 'HTML Dasar',
      'judul': 'Belajar struktur HTML dan membuat halaman web yang responsif',
      'deskripsi': 'Materi dasar HTML.',
      'estimasi_waktu': 20,
    });
    final quiz = QuizModule(
      materiId: '1',
      idKuis: 'KUIS-001',
      title: 'Evaluasi HTML dan dasar pembuatan halaman web',
      category: 'HTML Dasar',
      accentColor: Colors.blue,
      status: QuizStatus.needsImprovement,
      score: 60,
      totalQuestions: 10,
      estimatedMinutes: 20,
      kkmPercent: 75,
      topicLabel: 'HTML Dasar',
      questions: const [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: 204,
              children: [
                ModuleCard(
                  module: module,
                  compact: true,
                  onTap: () => moduleOpened = true,
                ),
                QuizModuleCard(
                  module: quiz,
                  compact: true,
                  onStart: () => quizOpened = true,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      find.text('Belajar struktur HTML dan membuat halaman web yang responsif'),
      findsOneWidget,
    );
    expect(
      find.text('Evaluasi HTML dan dasar pembuatan halaman web'),
      findsOneWidget,
    );

    await tester.tap(find.byType(ModuleCard));
    await tester.tap(find.byType(QuizModuleCard));
    expect(moduleOpened, isTrue);
    expect(quizOpened, isTrue);
  });
}
