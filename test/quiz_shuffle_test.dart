import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_project/models/quiz.dart';

void main() {
  test('shuffling options preserves correct answers and option images', () {
    final question = QuizQuestion.fromJson({
      'id': 1,
      'tipe': 'multiple_answer',
      'pertanyaan': 'Pilih jawaban yang benar',
      'opsi': [
        {'teks': 'Salah', 'gambar': '/images/wrong.png'},
        {'teks': 'Benar A', 'gambar': '/images/a.png'},
        {'teks': 'Benar B', 'gambar': '/images/b.png'},
      ],
      'correct_index': 1,
      'correct_indices': [1, 2],
      'poin': 5,
    });

    final shuffled = question.shuffledOptions(random: Random(42));

    expect(
      shuffled.answerIndices.map((index) => shuffled.options[index]).toSet(),
      {'Benar A', 'Benar B'},
    );
    for (var index = 0; index < shuffled.options.length; index++) {
      final originalIndex = shuffled.optionOriginalIndices[index];
      expect(shuffled.options[index], question.options[originalIndex]);
      expect(
        shuffled.optionImages[index],
        question.optionImages[originalIndex],
      );
    }
  });

  test('attempt shuffle flags control order and option randomization', () {
    final module = QuizModule.fromJson(
      {
        'id_kuis': 'KUIS-SHUFFLE',
        'judul_materi': 'Kuis pengacakan',
        'total_soal': 3,
        'kkm': 70,
        'acak_soal': true,
        'acak_jawaban': true,
        'soal': [
          for (var id = 1; id <= 3; id++)
            {
              'id': id,
              'tipe': 'pilihan_ganda',
              'pertanyaan': 'Soal $id',
              'opsi': [
                {'teks': 'Salah $id'},
                {'teks': 'Benar $id'},
              ],
              'correct_index': 1,
              'correct_indices': [1],
              'poin': 5,
            },
        ],
      },
      materiId: '1',
      category: null,
      accentColor: Colors.blue,
    );

    final attempt = module.questionsForAttempt(random: Random(42));

    expect(module.shuffleQuestions, isTrue);
    expect(module.shuffleAnswers, isTrue);
    expect(attempt.map((question) => question.id).toSet(), {1, 2, 3});
    expect(attempt.map((question) => question.id), isNot([1, 2, 3]));
    for (final question in attempt) {
      expect(question.options[question.correctIndex], 'Benar ${question.id}');
      expect(question.optionOriginalIndices, containsAll([0, 1]));
    }
  });

  test('disabled shuffle flags keep API order and choices unchanged', () {
    final first = QuizQuestion.fromJson({
      'id': 1,
      'pertanyaan': 'Pertama',
      'opsi': [
        {'teks': 'A'},
        {'teks': 'B'},
      ],
      'correct_index': 1,
      'poin': 1,
    });
    final second = QuizQuestion.fromJson({
      'id': 2,
      'pertanyaan': 'Kedua',
      'opsi': [
        {'teks': 'C'},
        {'teks': 'D'},
      ],
      'correct_index': 0,
      'poin': 1,
    });
    final module = QuizModule(
      materiId: '1',
      idKuis: 'KUIS-URUT',
      title: 'Kuis berurutan',
      accentColor: Colors.blue,
      status: QuizStatus.newChallenge,
      totalQuestions: 2,
      estimatedMinutes: 1,
      kkmPercent: 70,
      topicLabel: 'Materi',
      questions: [first, second],
    );

    final attempt = module.questionsForAttempt(random: Random(42));

    expect(attempt.map((question) => question.id), [1, 2]);
    expect(attempt.first.options, ['A', 'B']);
    expect(attempt.first.correctIndex, 1);
  });
}
