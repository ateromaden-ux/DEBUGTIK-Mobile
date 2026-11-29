import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/models/quiz.dart';
import 'package:mobile_project/pages/test_page.dart';
import 'package:mobile_project/widgets/quiz/quiz_module_card.dart';

void main() {
  test('unattempted API progress does not produce a score or pass status', () {
    final quiz = PublishedQuiz.fromJson({
      'id': 1,
      'progres': {'selesai': true, 'nilai_kuis': 0, 'total_percobaan': 0},
    });

    expect(quiz.hasAttempt, isFalse);
    expect(quiz.score, isNull);
    expect(quiz.isCompleted, isFalse);
  });

  test('score below KKM cannot be marked as passed by API status', () {
    final quiz = PublishedQuiz.fromJson({
      'id': 1,
      'kkm': 75,
      'progres': {'selesai': true, 'nilai_kuis': 0, 'total_percobaan': 1},
    });

    expect(quiz.hasAttempt, isTrue);
    expect(quiz.score, 0);
    expect(quiz.isCompleted, isFalse);
  });

  test('published quizzes follow the selected teacher filter', () {
    final budiQuiz = PublishedQuiz.fromJson({
      'id': 1,
      'guru': {'id': 10, 'name': 'Pak Budi'},
    });
    final afrezzaQuiz = PublishedQuiz.fromJson({
      'id': 2,
      'guru': {'id': 20, 'name': 'Afrezza'},
    });
    final quizzes = [budiQuiz, afrezzaQuiz];

    expect(filterQuizzesByGuru(quizzes, null).map((quiz) => quiz.id), [1, 2]);
    expect(filterQuizzesByGuru(quizzes, 10).map((quiz) => quiz.id), [1]);
    expect(filterQuizzesByGuru(quizzes, 30), isEmpty);
  });

  testWidgets('unattempted quiz is shown in red without a score', (
    WidgetTester tester,
  ) async {
    final quiz = QuizModule(
      materiId: '1',
      idKuis: 'KUIS-01',
      title: 'Ulangan Harian 1',
      accentColor: Colors.blue,
      status: QuizStatus.newChallenge,
      score: null,
      totalQuestions: 1,
      estimatedMinutes: 2,
      kkmPercent: 75,
      topicLabel: 'Materi',
      questions: const [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuizModuleCard(module: quiz, onStart: () {}),
        ),
      ),
    );

    expect(find.text('Belum dikerjakan'), findsOneWidget);
    expect(
      find.text('Belum dikerjakan. Mulai kuis untuk mendapatkan nilai.'),
      findsOneWidget,
    );
    expect(find.textContaining('Nilai:'), findsNothing);
    expect(find.text('Lulus KKM'), findsNothing);

    final status = tester.widget<Text>(find.text('Belum dikerjakan'));
    expect(status.style?.color, const Color(0xFFB91C1C));
  });
}
