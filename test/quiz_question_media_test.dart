import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/config/app_config.dart';
import 'package:mobile_project/models/quiz.dart';
import 'package:mobile_project/pages/modal_test_page.dart';

void main() {
  test('quiz questions parse type and question/option image URLs', () {
    final question = QuizQuestion.fromJson({
      'id': 1,
      'tipe': 'pilihan_ganda',
      'pertanyaan': 'Perhatikan gambar',
      'gambar_pertanyaan': ['/api/kuis/gambar/10'],
      'opsi': [
        {'teks': 'Opsi A'},
        {'teks': 'Opsi B'},
        {'teks': 'Opsi C'},
        {'teks': '', 'gambar': '/api/kuis/gambar/11'},
        {'teks': '', 'gambar': '/api/kuis/gambar/12'},
      ],
      'correct_index': 0,
      'poin': 5,
    });

    expect(question.type, 'pilihan_ganda');
    expect(question.questionImages, ['/api/kuis/gambar/10']);
    expect(question.options, ['Opsi A', 'Opsi B', 'Opsi C', '', '']);
    expect(question.optionImages, [
      null,
      null,
      null,
      '/api/kuis/gambar/11',
      '/api/kuis/gambar/12',
    ]);
  });

  test('multiple-answer questions parse all correct option indexes', () {
    final question = QuizQuestion.fromJson({
      'id': 2,
      'tipe': 'multiple_answer',
      'pertanyaan': 'Pilih semua jawaban',
      'opsi': [
        {'teks': 'Opsi A'},
        {'teks': 'Opsi B'},
        {'teks': 'Opsi C'},
      ],
      'correct_index': 0,
      'correct_indices': [0, 2],
      'poin': 5,
    });

    expect(question.isMultipleAnswer, isTrue);
    expect(question.answerIndices, [0, 2]);
  });

  testWidgets('essay question shows a text response field instead of choices', (
    tester,
  ) async {
    final module = QuizModule(
      materiId: '1',
      idKuis: 'KUIS-ESSAY',
      title: 'Kuis Esai',
      accentColor: Colors.blue,
      status: QuizStatus.newChallenge,
      totalQuestions: 1,
      estimatedMinutes: 1,
      kkmPercent: 75,
      topicLabel: 'Materi',
      questions: const [
        QuizQuestion(
          id: 1,
          prompt: 'Jelaskan jawabanmu',
          type: 'essay',
          options: [],
          correctIndex: 0,
          explanation: '',
          poin: 5,
          waktu: 60,
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp(home: ModalTestPage(module: module)));

    expect(find.text('Jawaban Esai:'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Pilihan Jawaban:'), findsNothing);
    expect(find.text('Tulis Jawaban'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Jawaban siswa');
    await tester.pump();

    expect(find.text('Kirim Jawaban'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('question and answer images are rendered', (tester) async {
    final question = QuizQuestion.fromJson({
      'id': 1,
      'tipe': 'pilihan_ganda',
      'pertanyaan': 'Perhatikan gambar',
      'gambar_pertanyaan': ['/api/kuis/gambar/10'],
      'opsi': [
        {'teks': '', 'gambar': '/api/kuis/gambar/11'},
      ],
      'correct_index': 0,
      'poin': 5,
    });
    final module = QuizModule(
      materiId: '1',
      idKuis: 'KUIS-IMAGE',
      title: 'Kuis Gambar',
      accentColor: Colors.blue,
      status: QuizStatus.newChallenge,
      totalQuestions: 1,
      estimatedMinutes: 1,
      kkmPercent: 75,
      topicLabel: 'Materi',
      questions: [question],
    );

    await tester.pumpWidget(MaterialApp(home: ModalTestPage(module: module)));

    expect(find.byType(Image), findsNWidgets(2));
    final questionImage = tester.widget<Image>(find.byType(Image).first);
    expect(
      (questionImage.image as NetworkImage).url,
      Uri.parse(AppConfig.baseUrl).resolve('/api/kuis/gambar/10').toString(),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
