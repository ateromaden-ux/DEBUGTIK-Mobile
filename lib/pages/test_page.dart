import 'package:flutter/material.dart';

import '../models/quiz.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/offline_cache_service.dart';
import '../services/quiz_service.dart';
import '../theme/app_colors.dart';
import '../widgets/main_scaffold.dart';
import '../widgets/quiz/quiz_module_card.dart';
import '../widgets/quiz/quiz_summary_card.dart';
import '../widgets/quiz/quiz_tips_card.dart';
import 'modal_test_page.dart';

/// Model kuis yang telah dipublish oleh guru dari web portal
class PublishedQuiz {
  final int id;
  final String idKuis;
  final String namaKuis;
  final String deskripsi;
  final int? materiId;
  final String kategori;
  final int kkm;
  final int totalSoal;
  final int estimasiMenit;
  final String? publishedAt;
  final String? guruName;
  final int? guruId;
  final bool isCompleted;
  final int? score;
  final int totalPercobaan; // berapa kali sudah dikerjakan

  const PublishedQuiz({
    required this.id,
    required this.idKuis,
    required this.namaKuis,
    required this.deskripsi,
    this.materiId,
    required this.kategori,
    required this.kkm,
    required this.totalSoal,
    required this.estimasiMenit,
    this.publishedAt,
    this.guruName,
    this.guruId,
    this.isCompleted = false,
    this.score,
    this.totalPercobaan = 0,
  });

  factory PublishedQuiz.fromJson(Map<String, dynamic> json) {
    final guru = json['guru'] as Map<String, dynamic>?;
    final progres = json['progres'] as Map<String, dynamic>?;
    final totalPercobaan = (progres?['total_percobaan'] as num?)?.toInt() ?? 0;
    final score = (progres?['nilai_kuis'] as num?)?.toInt();
    final kkm = (json['kkm'] as num?)?.toInt() ?? 75;
    return PublishedQuiz(
      id: json['id'] as int,
      idKuis: json['id_kuis'] as String? ?? 'KUIS',
      namaKuis: json['nama_kuis'] as String? ?? 'Kuis Mandiri',
      deskripsi: json['deskripsi'] as String? ?? '',
      materiId: json['materi_id'] as int?,
      kategori: json['kategori'] as String? ?? 'Kuis Mandiri',
      kkm: kkm,
      totalSoal: json['total_soal'] as int? ?? 5,
      estimasiMenit: json['estimasi_menit'] as int? ?? 15,
      publishedAt: json['published_at'] as String?,
      guruName: guru?['name'] as String?,
      guruId: guru?['id'] as int?,
      isCompleted:
          progres?['selesai'] as bool? ??
          (totalPercobaan > 0 && score != null && score >= kkm),
      score: totalPercobaan > 0 ? score : null,
      totalPercobaan: totalPercobaan,
    );
  }

  bool get hasAttempt => totalPercobaan > 0;
}

List<PublishedQuiz> filterQuizzesByGuru(
  List<PublishedQuiz> quizzes,
  int? guruId,
) {
  if (guruId == null) return quizzes;
  return quizzes.where((quiz) => quiz.guruId == guruId).toList();
}

/// Halaman Kuis / Evaluasi (tab index 1)
class TestPage extends StatefulWidget {
  const TestPage({super.key});

  @override
  State<TestPage> createState() => _TestPageState();
}

class _TestPageState extends State<TestPage> {
  final GlobalKey<QuizSummaryCardState> _summaryKey =
      GlobalKey<QuizSummaryCardState>();
  List<PublishedQuiz> _quizList = [];
  int? _selectedGuruId;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadQuizzes();
  }

  Future<void> _loadQuizzes() async {
    await _summaryKey.currentState?.fetchRekap();
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await AuthService.getToken();
      final response = await ApiService.get('/kuis/daftar', token: token);

      final data = response['data'] as List<dynamic>;
      final quizzes = data
          .map((json) => PublishedQuiz.fromJson(json as Map<String, dynamic>))
          .toList();
      await OfflineCacheService.cacheQuizList(data);

      if (!mounted) return;
      setState(() {
        _quizList = quizzes;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final cached = await OfflineCacheService.getCachedQuiz();
      if (!mounted) return;
      if (cached != null && cached.isNotEmpty) {
        final quizzes = cached
            .map((json) => PublishedQuiz.fromJson(json))
            .toList();
        setState(() {
          _quizList = quizzes;
          _isLoading = false;
          _errorMessage = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Menampilkan kuis dari cache offline'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat kuis: $e';
      });
    }
  }

  Future<void> _openQuiz(PublishedQuiz quiz, {bool review = false}) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final quizModule = await QuizService.getQuiz(
        materiId: quiz.id.toString(),
        category: quiz.kategori,
      );

      if (!mounted) return;
      Navigator.of(context).pop();

      Navigator.of(context)
          .push(
            MaterialPageRoute(
              fullscreenDialog: true,
              builder: (_) =>
                  ModalTestPage(module: quizModule, reviewMode: review),
            ),
          )
          .then((_) {
            _loadQuizzes();
          });
    } on ApiException catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppColors.rose500),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visibleQuizzes = filterQuizzesByGuru(_quizList, _selectedGuruId);

    return MainScaffold(
      currentIndex: 1,
      headerSubtitle: 'Kuis',
      onRefresh: _loadQuizzes,
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: _isLoading
            ? const [
                SizedBox(
                  height: 320,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ]
            : _errorMessage != null
            ? [
                SizedBox(
                  height: 320,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 48,
                            color: scheme.error,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadQuizzes,
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ]
            : [
                QuizSummaryCard(
                  key: _summaryKey,
                  onGuruChanged: (guruId) {
                    setState(() => _selectedGuruId = guruId);
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Evaluasi Berjalan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${visibleQuizzes.length} KUIS AKTIF',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (visibleQuizzes.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        _selectedGuruId == null
                            ? 'Belum ada kuis yang dipublish oleh guru.'
                            : 'Guru ini belum memiliki kuis yang dipublish.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: visibleQuizzes.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 204,
                        ),
                    itemBuilder: (context, index) {
                      return _buildQuizCard(
                        visibleQuizzes[index],
                        index,
                        compact: true,
                      );
                    },
                  ),
                const QuizTipsCard(),
              ],
      ),
    );
  }

  Widget _buildQuizCard(PublishedQuiz quiz, int index, {bool compact = false}) {
    // Topik label — tambahkan info percobaan jika sudah pernah dikerjakan
    String topicLabel = quiz.guruName != null
        ? 'Guru: ${quiz.guruName}'
        : quiz.kategori;
    if (quiz.totalPercobaan > 0) {
      topicLabel += ' • Percobaan ke-${quiz.totalPercobaan + 1}';
    }

    final stubModule = QuizModule(
      materiId: quiz.id.toString(),
      idKuis: quiz.idKuis,
      title: quiz.namaKuis,
      category: quiz.kategori,
      accentColor: Theme.of(context).colorScheme.primary,
      status: !quiz.hasAttempt
          ? QuizStatus.newChallenge
          : quiz.isCompleted
          ? QuizStatus.completed
          : QuizStatus.needsImprovement,
      score: quiz.score,
      totalQuestions: quiz.totalSoal,
      estimatedMinutes: quiz.estimasiMenit,
      kkmPercent: quiz.kkm,
      topicLabel: topicLabel,
      topicNote: quiz.deskripsi.isNotEmpty
          ? quiz.deskripsi
          : 'Uji pemahaman kuis dengan soal pilihan ganda interaktif.',
      questions: const [],
    );

    return QuizModuleCard(
      module: stubModule,
      index: index,
      compact: compact,
      // Tombol Ulangi / Mulai → langsung buka kuis (nilai pertama tetap tersimpan di backend)
      onStart: () => _openQuiz(quiz),
      onReview: null,
    );
  }
}
