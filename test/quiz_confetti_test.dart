import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/models/quiz.dart';
import 'package:mobile_project/pages/modal_test_page.dart';
import 'package:mobile_project/widgets/quiz/quiz_confetti_overlay.dart';

void main() {
  testWidgets('multiple-answer questions allow selecting multiple options', (
    tester,
  ) async {
    await tester.pumpWidget(_multipleAnswerQuizApp());

    expect(find.text('Pilih semua jawaban yang benar:'), findsOneWidget);
    await tester.tap(find.text('Jawaban benar 1'));
    await tester.pump();
    await tester.tap(find.text('Jawaban benar 2'));
    await tester.pump();

    expect(find.text('Konfirmasi Jawaban'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(2));

    await tester.tap(find.text('Konfirmasi Jawaban'));
    await tester.pump();

    final overlay = tester.state<QuizConfettiOverlayState>(
      find.byType(QuizConfettiOverlay),
    );
    expect(overlay.isAnimating, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('answer selection enables and highlights confirmation', (
    tester,
  ) async {
    await tester.pumpWidget(_quizApp());

    expect(find.text('Pilih satu jawaban'), findsOneWidget);
    final disabledButton = tester.widget<ElevatedButton>(
      find
          .ancestor(
            of: find.text('Pilih satu jawaban'),
            matching: find.byType(ElevatedButton),
          )
          .first,
    );
    expect(disabledButton.onPressed, isNull);

    await tester.tap(find.text('Jawaban benar'));
    await tester.pump();

    expect(find.text('Konfirmasi Jawaban'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    final enabledButton = tester.widget<ElevatedButton>(
      find
          .ancestor(
            of: find.text('Konfirmasi Jawaban'),
            matching: find.byType(ElevatedButton),
          )
          .first,
    );
    expect(enabledButton.onPressed, isNotNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('correct answer starts the confetti burst', (tester) async {
    await tester.pumpWidget(_quizApp());

    await tester.tap(find.text('Jawaban benar'));
    await tester.pump();
    await tester.tap(find.text('Konfirmasi Jawaban'));
    await tester.pump();

    final overlay = tester.state<QuizConfettiOverlayState>(
      find.byType(QuizConfettiOverlay),
    );
    expect(overlay.isAnimating, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('incorrect answer does not start the confetti burst', (
    tester,
  ) async {
    await tester.pumpWidget(_quizApp());

    await tester.tap(find.text('Jawaban salah'));
    await tester.pump();
    await tester.tap(find.text('Konfirmasi Jawaban'));
    await tester.pump();

    final overlay = tester.state<QuizConfettiOverlayState>(
      find.byType(QuizConfettiOverlay),
    );
    expect(overlay.isAnimating, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('system reduce-motion setting skips the confetti burst', (
    tester,
  ) async {
    await tester.pumpWidget(_quizApp(disableAnimations: true));

    await tester.tap(find.text('Jawaban benar'));
    await tester.pump();
    await tester.tap(find.text('Konfirmasi Jawaban'));
    await tester.pump();

    final overlay = tester.state<QuizConfettiOverlayState>(
      find.byType(QuizConfettiOverlay),
    );
    expect(overlay.isAnimating, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Widget _quizApp({bool disableAnimations = false}) {
  return MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(disableAnimations: disableAnimations),
      child: child!,
    ),
    home: ModalTestPage(
      module: QuizModule(
        materiId: '1',
        idKuis: 'KUIS-01',
        title: 'Kuis Test',
        accentColor: Colors.blue,
        status: QuizStatus.newChallenge,
        totalQuestions: 1,
        estimatedMinutes: 2,
        kkmPercent: 75,
        topicLabel: 'Materi Test',
        questions: const [
          QuizQuestion(
            id: 1,
            prompt: 'Pilih jawaban yang benar',
            options: ['Jawaban benar', 'Jawaban salah'],
            correctIndex: 0,
            explanation: '',
            poin: 1,
            waktu: 120,
          ),
        ],
      ),
    ),
  );
}

Widget _multipleAnswerQuizApp() {
  return MaterialApp(
    home: ModalTestPage(
      module: QuizModule(
        materiId: '1',
        idKuis: 'KUIS-MULTI',
        title: 'Kuis Multiple Answer',
        accentColor: Colors.blue,
        status: QuizStatus.newChallenge,
        totalQuestions: 1,
        estimatedMinutes: 2,
        kkmPercent: 75,
        topicLabel: 'Materi Test',
        questions: const [
          QuizQuestion(
            id: 1,
            prompt: 'Pilih semua jawaban yang benar',
            type: 'multiple_answer',
            options: [
              'Jawaban benar 1',
              'Jawaban benar 2',
              'Jawaban salah',
            ],
            correctIndex: 0,
            correctIndices: [0, 1],
            explanation: '',
            poin: 1,
            waktu: 120,
          ),
        ],
      ),
    ),
  );
}
