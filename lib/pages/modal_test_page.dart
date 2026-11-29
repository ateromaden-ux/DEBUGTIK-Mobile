import 'dart:async';

import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../models/quiz.dart';
import '../services/quiz_service.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../widgets/code_terminal_card.dart';
import '../widgets/quiz/quiz_confetti_overlay.dart';

enum _ViewMode { attempt, result }

/// Halaman kuis saat "dimasukin" (dibuka) — dipakai untuk 2 keperluan:
/// - Mengerjakan kuis baru / mengulang kuis (reviewMode = false)
/// - Melihat pembahasan kuis yang sudah selesai (reviewMode = true)
///
/// Dibuka sebagai fullscreen dialog dari [TestPage].
class ModalTestPage extends StatefulWidget {
  final QuizModule module;
  final bool reviewMode;

  const ModalTestPage({
    super.key,
    required this.module,
    this.reviewMode = false,
  });

  @override
  State<ModalTestPage> createState() => _ModalTestPageState();
}

class _ModalTestPageState extends State<ModalTestPage> {
  late List<QuizQuestion> _questions;
  _ViewMode _mode = _ViewMode.attempt;

  int _index = 0;
  Set<int> _selectedIndices = <int>{};
  bool _confirmed = false;
  final Map<int, bool> _correctByQuestion = {};
  int _remainingSeconds = 0;
  Timer? _questionTimer;
  final TextEditingController _essayAnswerController = TextEditingController();

  // Menyimpan jawaban siswa untuk submit ke API
  final List<Map<String, dynamic>> _jawabanList = [];

  // Hasil submit dari API
  QuizSubmitResult? _submitResult;
  bool _isSubmitting = false;
  final _confettiKey = GlobalKey<QuizConfettiOverlayState>();

  @override
  void initState() {
    super.initState();
    _questions = widget.reviewMode
        ? List<QuizQuestion>.of(widget.module.questions)
        : widget.module.questionsForAttempt();
    if (_questions.isNotEmpty) {
      _remainingSeconds = _timeLimitForQuestion(0) ?? 0;
      _startQuestionTimer();
    }
    if (widget.reviewMode && _questions.isNotEmpty) {
      if (!_current.isEssay) {
        _selectedIndices = _current.answerIndices.toSet();
      }
      _confirmed = true;
    }
  }

  QuizQuestion get _current => _questions[_index];
  bool get _isLast => _index == _questions.length - 1;
  int get _totalPoinNonEssay => _questions
      .where((question) => !question.isEssay)
      .fold(0, (total, question) => total + question.poin);
  int get _poinDapatLokal => _questions.fold(
    0,
    (total, question) =>
        total +
        (!question.isEssay && (_correctByQuestion[question.id] ?? false)
            ? question.poin
            : 0),
  );

  int? _timeLimitForQuestion(int index) {
    final configuredTime = _questions[index].waktu;
    return configuredTime == null || configuredTime <= 0
        ? null
        : configuredTime;
  }

  Duration get _motionDuration => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 180);

  void _startQuestionTimer() {
    _questionTimer?.cancel();
    if (widget.reviewMode || _mode != _ViewMode.attempt || _questions.isEmpty) {
      return;
    }

    final timeLimit = _timeLimitForQuestion(_index);
    if (timeLimit == null) {
      return;
    }
    _remainingSeconds = timeLimit;

    _questionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() => _remainingSeconds = 0);
        _goNext(timedOut: true);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _selectOption(int i) {
    if (_confirmed) return;
    setState(() {
      if (_current.isMultipleAnswer) {
        if (!_selectedIndices.add(i)) _selectedIndices.remove(i);
      } else {
        _selectedIndices = {i};
      }
    });
  }

  bool _isSelectionCorrect(QuizQuestion question) {
    final correctIndices = question.answerIndices.toSet();
    return _selectedIndices.length == correctIndices.length &&
        _selectedIndices.containsAll(correctIndices);
  }

  void _recordSelectedOptions(QuizQuestion question) {
    final indices = _selectedIndices.toList()..sort();
    final answers = indices.map((index) {
      final text = index < question.options.length
          ? question.options[index]
          : '';
      final originalIndex = _originalOptionIndex(question, index);
      return text.isNotEmpty
          ? text
          : String.fromCharCode(65 + originalIndex);
    }).toList();

    if (question.isMultipleAnswer) {
      _recordAnswer(question, answers);
      return;
    }

    final index = indices.first;
    final text = index < question.options.length ? question.options[index] : '';
    final letter = String.fromCharCode(
      65 + _originalOptionIndex(question, index),
    );
    _recordAnswer(question, answers, teks: text, pilihan: letter);
  }

  int _originalOptionIndex(QuizQuestion question, int displayedIndex) {
    return displayedIndex < question.optionOriginalIndices.length
        ? question.optionOriginalIndices[displayedIndex]
        : displayedIndex;
  }

  void _confirmAnswer() {
    if (_current.isEssay) {
      final answer = _essayAnswerController.text.trim();
      if (answer.isEmpty) return;
      _recordAnswer(_current, [answer], teks: answer);
      setState(() => _confirmed = true);
      return;
    }

    if (_selectedIndices.isEmpty) return;
    final currentQ = _questions[_index];
    final isCorrect = _isSelectionCorrect(currentQ);
    _recordSelectedOptions(currentQ);
    setState(() {
      _confirmed = true;
      _correctByQuestion[currentQ.id] = isCorrect;
    });
    if (isCorrect && !MediaQuery.disableAnimationsOf(context)) {
      _confettiKey.currentState?.play();
    }
  }

  void _recordAnswer(
    QuizQuestion question,
    List<String> answers, {
    String? teks,
    String? pilihan,
  }) {
    _jawabanList.removeWhere((item) => item['id_soal'] == question.id);
    final answer = <String, dynamic>{
      'id_soal': question.id,
      'jawaban': answers,
    };
    if (teks != null) answer['teks'] = teks;
    if (pilihan != null) answer['pilihan'] = pilihan;
    _jawabanList.add(answer);
  }

  void _goNext({bool timedOut = false}) {
    _questionTimer?.cancel();

    // Pastikan jawaban tersimpan jika belum
    if (_current.isEssay) {
      final answer = _essayAnswerController.text.trim();
      if (answer.isNotEmpty) {
        _recordAnswer(_current, [answer], teks: answer);
      } else if (timedOut) {
        _recordAnswer(_current, ['']);
      }
    } else if (_selectedIndices.isNotEmpty) {
      _recordSelectedOptions(_current);
      _correctByQuestion[_current.id] = _isSelectionCorrect(_current);
    } else if (timedOut) {
      final currentQ = _questions[_index];
      _recordAnswer(currentQ, ['']);
      if (!currentQ.isEssay) {
        _correctByQuestion[currentQ.id] = false;
      }
    }

    if (_isLast) {
      if (widget.reviewMode) {
        Navigator.of(context).pop();
      } else {
        _submitJawaban();
      }
      return;
    }
    setState(() {
      _index++;
      if (widget.reviewMode) {
        _selectedIndices = _current.isEssay
            ? <int>{}
            : _current.answerIndices.toSet();
        _confirmed = true;
      } else {
        _selectedIndices = <int>{};
        _confirmed = false;
        _essayAnswerController.clear();
      }
      _remainingSeconds = _timeLimitForQuestion(_index) ?? 0;
    });
    _startQuestionTimer();
  }

  Future<void> _submitJawaban() async {
    _questionTimer?.cancel();
    setState(() => _isSubmitting = true);

    try {
      final result = await QuizService.submitQuiz(
        materiId: widget.module.materiId,
        jawaban: _jawabanList,
      );

      if (!mounted) return;
      setState(() {
        _submitResult = result;
        _mode = _ViewMode.result;
        _isSubmitting = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal submit: ${e.message}'),
          backgroundColor: AppColors.rose500,
        ),
      );
    }
  }

  void _goPrev() {
    if (_index == 0) return;
    setState(() {
      _index--;
      if (widget.reviewMode) {
        _selectedIndices = _current.isEssay
            ? <int>{}
            : _current.answerIndices.toSet();
        _confirmed = true;
      }
    });
  }

  void _restart() {
    _jawabanList.clear();
    setState(() {
      _questions = widget.reviewMode
          ? List<QuizQuestion>.of(widget.module.questions)
          : widget.module.questionsForAttempt();
      _index = 0;
      _selectedIndices = <int>{};
      _confirmed = false;
      _essayAnswerController.clear();
      _correctByQuestion.clear();
      _submitResult = null;
      _mode = _ViewMode.attempt;
      _remainingSeconds = _questions.isEmpty
          ? 0
          : (_timeLimitForQuestion(0) ?? 0);
    });
    _startQuestionTimer();
  }

  @override
  void dispose() {
    _questionTimer?.cancel();
    _essayAnswerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Scaffold(
          backgroundColor: AppColors.quizCanvas,
          body: SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                if (_mode == _ViewMode.attempt) _buildProgressBar(),
                Expanded(
                  child: _mode == _ViewMode.result
                      ? _buildResultView()
                      : _buildQuestionView(),
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(child: QuizConfettiOverlay(key: _confettiKey)),
      ],
    );
  }

  // ---------------- Top bar ----------------
  Widget _buildTopBar() {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppColors.quizChrome,
        border: Border(bottom: BorderSide(color: AppColors.quizChromeMuted)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: AppColors.slate50),
                tooltip: 'Tutup Kuis',
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  widget.reviewMode
                      ? 'Pembahasan: ${widget.module.title}'
                      : widget.module.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.slate50,
                  ),
                ),
              ),
              if (_mode == _ViewMode.attempt)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.quizChromeMuted,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Soal ${_index + 1}/${_questions.length}',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.sky100,
                    ),
                  ),
                ),
              if (_mode == _ViewMode.attempt &&
                  !widget.reviewMode &&
                  _timeLimitForQuestion(_index) != null) ...[
                const SizedBox(width: 8),
                AnimatedContainer(
                  duration: _motionDuration,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _remainingSeconds <= 10
                        ? AppColors.quizWarningSurface
                        : AppColors.quizChromeMuted,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        size: 14,
                        color: _remainingSeconds <= 10
                            ? AppColors.rose300
                            : AppColors.sky100,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${_remainingSeconds}s',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _remainingSeconds <= 10
                              ? AppColors.rose300
                              : AppColors.sky100,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressBar() {
    final progress = (_index + (_confirmed ? 1 : 0)) / _questions.length;
    return ClipRRect(
      child: LinearProgressIndicator(
        value: progress.clamp(0, 1),
        minHeight: 4,
        backgroundColor: AppColors.quizBorder,
        valueColor: AlwaysStoppedAnimation(widget.module.accentColor),
      ),
    );
  }

  // ---------------- Question view ----------------
  Widget _buildQuestionView() {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Question Header Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.quizSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.quizBorder),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.sky100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Pertanyaan ${_index + 1} dari ${_questions.length}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.sky700,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.quizCanvas,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${_current.poin} Poin',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.slate700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          AnimatedSwitcher(
                            duration: _motionDuration,
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(0, 0.04),
                                      end: Offset.zero,
                                    ).animate(animation),
                                    child: child,
                                  ),
                                ),
                            child: Text(
                              _current.prompt,
                              key: ValueKey(_current.id),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                                height: 1.45,
                              ),
                            ),
                          ),
                          if (_current.questionImages.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            ..._current.questionImages.map(
                              (url) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _buildQuizImage(url, height: 220),
                              ),
                            ),
                          ],
                          if (_current.codeSnippet != null) ...[
                            const SizedBox(height: 14),
                            CodeTerminalCard(
                              title: 'CUPLIKAN KODE',
                              filename: _current.codeFilename ?? 'kode',
                              accent: widget.module.accentColor,
                              codeLines: _current.codeSnippet!,
                            ),
                          ],
                        ],
                      ),
                    ),

                    if (_current.isEssay) ...[
                      const SizedBox(height: 16),
                      const Padding(
                        padding: EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          'Jawaban Esai:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.slate600,
                          ),
                        ),
                      ),
                      if (widget.reviewMode)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: Text(
                            'Jawaban esai diperiksa oleh guru.',
                            style: TextStyle(color: AppColors.slate600),
                          ),
                        )
                      else
                        TextField(
                          controller: _essayAnswerController,
                          readOnly: _confirmed,
                          minLines: 4,
                          maxLines: 8,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Tulis jawabanmu di sini...',
                            filled: true,
                            fillColor: AppColors.quizOptionSurface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: AppColors.quizBorder,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(
                                color: AppColors.quizBorder,
                              ),
                            ),
                          ),
                        ),
                    ] else ...[
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 8),
                        child: Text(
                          _current.isMultipleAnswer
                              ? 'Pilih semua jawaban yang benar:'
                              : 'Pilihan Jawaban:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.slate600,
                          ),
                        ),
                      ),
                      ...List.generate(
                        _current.options.length,
                        (i) => _optionTile(i),
                      ),
                    ],

                    // Explanation Box: HANYA DITAMPILKAN JIKA GURU MENGISI PENJELASAN
                    if (_confirmed &&
                        !_current.isEssay &&
                        _current.hasExplanation) ...[
                      const SizedBox(height: 12),
                      _explanationBox(),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        _buildBottomActionBar(),
      ],
    );
  }

  String _resolveImageUrl(String url) {
    final imageUri = Uri.tryParse(url);
    final apiUri = Uri.parse(AppConfig.baseUrl);
    if (imageUri == null) return url;

    if (!imageUri.hasScheme) {
      return apiUri.resolve(url.startsWith('/') ? url : '/$url').toString();
    }

    return imageUri.toString();
  }

  Widget _buildQuizImage(String url, {required double height}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        _resolveImageUrl(url),
        width: double.infinity,
        height: height,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return SizedBox(
            height: height,
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => SizedBox(
          height: height,
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.broken_image_outlined, color: AppColors.slate500),
                SizedBox(height: 6),
                Text(
                  'Gambar tidak dapat dimuat',
                  style: TextStyle(color: AppColors.slate500, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _optionTile(int i) {
    final letter = String.fromCharCode(65 + i); // A, B, C, D, E
    final isSelected = _selectedIndices.contains(i);
    final isCorrect = _current.answerIndices.contains(i);

    Color borderColor = AppColors.quizBorder;
    Color bgColor = AppColors.quizOptionSurface;
    Color textColor = AppColors.slate800;
    Color badgeBg = AppColors.sky100;
    Color badgeFg = AppColors.primaryBlue;
    IconData? trailingIcon;
    Color? trailingColor;

    if (_confirmed) {
      if (isCorrect) {
        borderColor = AppColors.emerald500;
        bgColor = const Color(0xFFECFDF5);
        textColor = const Color(0xFF065F46);
        badgeBg = AppColors.emerald500;
        badgeFg = Colors.white;
        trailingIcon = Icons.check_circle_rounded;
        trailingColor = AppColors.emerald600;
      } else if (isSelected) {
        borderColor = AppColors.rose400;
        bgColor = const Color(0xFFFFF1F2);
        textColor = const Color(0xFF9F1239);
        badgeBg = AppColors.rose500;
        badgeFg = Colors.white;
        trailingIcon = Icons.cancel_rounded;
        trailingColor = AppColors.rose500;
      } else {
        textColor = AppColors.slate600;
        badgeBg = AppColors.slate200;
        badgeFg = AppColors.slate600;
      }
    } else if (isSelected) {
      borderColor = AppColors.primaryBlue;
      bgColor = AppColors.sky100;
      textColor = AppColors.sky700;
      badgeBg = AppColors.primaryBlue;
      badgeFg = Colors.white;
      trailingIcon = Icons.check_circle_rounded;
      trailingColor = AppColors.primaryBlue;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => _selectOption(i),
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: _motionDuration,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: borderColor,
                width: isSelected || (_confirmed && isCorrect) ? 2.0 : 1.0,
              ),
              boxShadow: isSelected && !_confirmed
                  ? [
                      BoxShadow(
                        color: AppColors.primaryBlue.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: _motionDuration,
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: badgeFg,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_current.options[i].isNotEmpty)
                        Text(
                          _current.options[i],
                          style: TextStyle(
                            fontSize: 14.5,
                            color: textColor,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      if (i < _current.optionImages.length &&
                          _current.optionImages[i] != null) ...[
                        if (_current.options[i].isNotEmpty)
                          const SizedBox(height: 8),
                        _buildQuizImage(_current.optionImages[i]!, height: 160),
                      ],
                    ],
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 10),
                  AnimatedSwitcher(
                    duration: _motionDuration,
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: Icon(
                      trailingIcon,
                      key: ValueKey(trailingIcon),
                      size: 22,
                      color: trailingColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _explanationBox() {
    if (!_current.hasExplanation) return const SizedBox.shrink();

    final isCorrect = _isSelectionCorrect(_current);
    final accent = isCorrect ? AppColors.emerald500 : const Color(0xFFF59E0B);
    final bg = isCorrect ? const Color(0xFFF0FDF4) : const Color(0xFFFFFBEB);
    final border = isCorrect
        ? const Color(0xFFBBF7D0)
        : const Color(0xFFFDE68A);
    final titleColor = isCorrect
        ? const Color(0xFF166534)
        : const Color(0xFF92400E);
    final bodyColor = isCorrect
        ? const Color(0xFF14532D)
        : const Color(0xFF78350F);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCorrect
                    ? Icons.check_circle_outline_rounded
                    : Icons.lightbulb_outline_rounded,
                size: 20,
                color: accent,
              ),
              const SizedBox(width: 8),
              Text(
                isCorrect ? 'Pembahasan Jawaban Benar:' : 'Pembahasan Jawaban:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: titleColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _current.explanation,
            style: TextStyle(fontSize: 13, height: 1.5, color: bodyColor),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.quizChrome,
        border: const Border(top: BorderSide(color: AppColors.quizChromeMuted)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Row(
              children: [
                if (widget.reviewMode && _index > 0)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: OutlinedButton(
                      onPressed: _goPrev,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        side: const BorderSide(color: AppColors.slate500),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Icon(
                        Icons.arrow_back,
                        size: 20,
                        color: AppColors.slate50,
                      ),
                    ),
                  ),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _primaryButtonAction(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _confirmed
                            ? (!_current.isEssay &&
                                      _isSelectionCorrect(_current)
                                  ? AppColors.emerald600
                                  : AppColors.primaryBlue)
                            : AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.quizDisabledAction,
                        disabledForegroundColor:
                            AppColors.quizDisabledActionText,
                        elevation: _hasCurrentAnswer ? 2 : 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : AnimatedSwitcher(
                              duration: _motionDuration,
                              transitionBuilder: (child, animation) =>
                                  FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  ),
                              child: Row(
                                key: ValueKey(_primaryButtonLabel()),
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_hasCurrentAnswer &&
                                      !_confirmed &&
                                      !widget.reviewMode) ...[
                                    const Icon(Icons.check_rounded, size: 18),
                                    const SizedBox(width: 8),
                                  ],
                                  Text(
                                    _primaryButtonLabel(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (_confirmed || widget.reviewMode) ...[
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 18,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  VoidCallback? _primaryButtonAction() {
    if (widget.reviewMode) return _goNext;
    if (!_confirmed) return _hasCurrentAnswer ? _confirmAnswer : null;
    return _goNext;
  }

  bool get _hasCurrentAnswer => _current.isEssay
      ? _essayAnswerController.text.trim().isNotEmpty
      : _selectedIndices.isNotEmpty;

  String _primaryButtonLabel() {
    if (widget.reviewMode) return _isLast ? 'Selesai' : 'Lanjut Pembahasan';
    if (!_confirmed) {
      if (_current.isEssay) {
        return _hasCurrentAnswer ? 'Kirim Jawaban' : 'Tulis Jawaban';
      }
      if (_current.isMultipleAnswer && !_hasCurrentAnswer) {
        return 'Pilih satu atau beberapa jawaban';
      }
      return _hasCurrentAnswer ? 'Konfirmasi Jawaban' : 'Pilih satu jawaban';
    }
    return _isLast ? 'Lihat Hasil' : 'Lanjut ke Soal Berikutnya';
  }

  // ---------------- Result view ----------------
  Widget _buildResultView() {
    final totalPoin = _submitResult?.totalPoin ?? _totalPoinNonEssay;
    final poinDapat = _submitResult?.poinDapat ?? _poinDapatLokal;
    final scorePercent =
        _submitResult?.nilaiAkhir ??
        (totalPoin > 0 ? (poinDapat / totalPoin * 100).round() : 0);
    final passed =
        _submitResult?.lulus ?? (scorePercent >= widget.module.kkmPercent);
    final pesanDariApi = _submitResult?.pesan.trim();
    final pesan = pesanDariApi != null && pesanDariApi.isNotEmpty
        ? pesanDariApi
        : passed
        ? 'Selamat! Nilaimu sudah memenuhi KKM. Pertahankan semangat belajarmu!'
        : 'Belum lulus kali ini. Pelajari kembali materi yang belum dikuasai, lalu coba lagi. Jangan menyerah, kamu pasti bisa!';
    final jumlahBenar =
        _submitResult?.hasilPerSoal.where((hasil) => hasil.benar).length ??
        _correctByQuestion.values.where((benar) => benar).length;
    final jumlahSoalDinilai = _questions.where((soal) => !soal.isEssay).length;
    final jumlahSalah = (jumlahSoalDinilai - jumlahBenar).clamp(
      0,
      jumlahSoalDinilai,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.quizSurface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.quizBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: passed
                        ? const Color(0xFFECFDF5)
                        : const Color(0xFFFFFBEB),
                    border: Border.all(
                      color: passed ? AppColors.emerald300 : AppColors.amber300,
                      width: 3,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '$scorePercent',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: passed
                            ? AppColors.emerald700
                            : AppColors.amber800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  passed ? 'Kuis Tuntas! 🎉' : 'Belum Lulus',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.slate900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  pesan,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.slate600,
                    height: 1.45,
                  ),
                ),
                if (totalPoin > 0) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Poin diperoleh: $poinDapat / $totalPoin',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.slate700,
                    ),
                  ),
                ],
                const SizedBox(height: 20),

                // Stat Breakdown
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.quizOptionSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.quizBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          const Text(
                            'Benar',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.slate600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$jumlahBenar',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.emerald700,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: AppColors.quizBorder,
                      ),
                      Column(
                        children: [
                          const Text(
                            'Salah',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.slate600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$jumlahSalah',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.rose500,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: AppColors.quizBorder,
                      ),
                      Column(
                        children: [
                          const Text(
                            'KKM',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.slate600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.module.kkmPercent}%',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.slate800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _restart,
                    icon: const Icon(Icons.replay_rounded, size: 18),
                    label: const Text(
                      'Ulangi Kuis',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.module.accentColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.slate700,
                      side: const BorderSide(color: AppColors.slate300),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Kembali ke Daftar Kuis',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
