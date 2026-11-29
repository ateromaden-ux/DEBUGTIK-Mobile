import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/models/quiz.dart';
import 'package:mobile_project/pages/modal_test_page.dart';

void main() {
  test('question time is parsed as an integer number of seconds', () {
    final question = QuizQuestion.fromJson({
      'id': 1,
      'pertanyaan': 'Pertanyaan?',
      'opsi': ['A', 'B'],
      'correct_index': 0,
      'poin': 1,
      'waktu': 12.8,
    });

    expect(question.waktu, 12);
  });

  testWidgets('question timer advances automatically when time runs out', (
    WidgetTester tester,
  ) async {
    final module = QuizModule(
      materiId: '1',
      idKuis: 'KUIS-01',
      title: 'Kuis Timer',
      accentColor: Colors.blue,
      status: QuizStatus.newChallenge,
      totalQuestions: 2,
      estimatedMinutes: 1,
      kkmPercent: 75,
      topicLabel: 'Materi',
      questions: const [
        QuizQuestion(
          id: 1,
          prompt: 'Soal pertama',
          options: ['A', 'B'],
          correctIndex: 0,
          explanation: '',
          poin: 1,
          waktu: 1,
        ),
        QuizQuestion(
          id: 2,
          prompt: 'Soal kedua',
          options: ['A', 'B'],
          correctIndex: 0,
          explanation: '',
          poin: 1,
          waktu: 10,
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp(home: ModalTestPage(module: module)));

    expect(find.text('1s'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.text('Pertanyaan 2 dari 2'), findsOneWidget);
    expect(find.text('10s'), findsOneWidget);
  });

  testWidgets('disabled question timer stays hidden and does not advance', (
    WidgetTester tester,
  ) async {
    final module = QuizModule(
      materiId: '1',
      idKuis: 'KUIS-02',
      title: 'Kuis Tanpa Timer',
      accentColor: Colors.blue,
      status: QuizStatus.newChallenge,
      totalQuestions: 2,
      estimatedMinutes: 1,
      kkmPercent: 75,
      topicLabel: 'Materi',
      questions: const [
        QuizQuestion(
          id: 1,
          prompt: 'Soal tanpa waktu',
          options: ['A', 'B'],
          correctIndex: 0,
          explanation: '',
          poin: 1,
        ),
        QuizQuestion(
          id: 2,
          prompt: 'Soal dengan waktu',
          options: ['A', 'B'],
          correctIndex: 0,
          explanation: '',
          poin: 1,
          waktu: 10,
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp(home: ModalTestPage(module: module)));

    expect(find.text('Soal tanpa waktu'), findsOneWidget);
    expect(find.byIcon(Icons.timer_outlined), findsNothing);
    await tester.pump(const Duration(seconds: 61));

    expect(find.text('Soal tanpa waktu'), findsOneWidget);
    expect(find.text('Soal 1/2'), findsOneWidget);
    expect(find.byIcon(Icons.timer_outlined), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
