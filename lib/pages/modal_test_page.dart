import 'package:flutter/material.dart';

import '../models/quiz.dart';
import '../services/quiz_service.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../widgets/code_terminal_card.dart';

enum _ViewMode { attempt, result }

/// Halaman kuis saat "dimasukin" (dibuka) — dipakai untuk 2 keperluan:
/// - Mengerjakan kuis baru / mengulang kuis (reviewMode = false)
/// - Melihat pembahasan kuis yang sudah selesai (reviewMode = true)
///
/// Dibuka sebagai fullscreen dialog dari [TestPage].
class ModalTestPage extends StatefulWidget {
  final QuizModule module;
  final bool reviewMode;

  const ModalTestPage({super.key, required this.module, this.reviewMode = false});

  @override
  State<ModalTestPage> createState() => _ModalTestPageState();
}

class _ModalTestPageState extends State<ModalTestPage> {
  late List<QuizQuestion> _questions;
  _ViewMode _mode = _ViewMode.attempt;

  int _index = 0;
  int? _selected;
  bool _confirmed = false;
  int _correctCount = 0;
  
  // Menyimpan jawaban siswa untuk submit ke API
  final List<Map<String, dynamic>> _jawabanList = [];
  
  // Hasil submit dari API
  QuizSubmitResult? _submitResult;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _questions = widget.module.questions;
    if (widget.reviewMode) {
      _selected = _questions[_index].correctIndex;
      _confirmed = true;
    }
  }

  QuizQuestion get _current => _questions[_index];
  bool get _isLast => _index == _questions.length - 1;

  void _selectOption(int i) {
    if (_confirmed) return;
    setState(() => _selected = i);
  }

  void _confirmAnswer() {
    if (_selected == null) return;
    final currentQ = _questions[_index];
    final selectedText = _selected! < currentQ.options.length ? currentQ.options[_selected!] : '';
    final letter = String.fromCharCode(65 + _selected!);
    _jawabanList.removeWhere((item) => item['id_soal'] == currentQ.id);
    _jawabanList.add({
      'id_soal': currentQ.id,
      'jawaban': [selectedText.isNotEmpty ? selectedText : letter],
      'teks': selectedText,
      'pilihan': letter,
    });
    setState(() {
      _confirmed = true;
      if (_selected == _current.correctIndex) _correctCount++;
    });
  }

  void _goNext() {
    // Pastikan jawaban tersimpan jika belum
    if (_selected != null) {
      final currentQ = _questions[_index];
      final selectedText = _selected! < currentQ.options.length ? currentQ.options[_selected!] : '';
      final letter = String.fromCharCode(65 + _selected!);
      _jawabanList.removeWhere((item) => item['id_soal'] == currentQ.id);
      _jawabanList.add({
        'id_soal': currentQ.id,
        'jawaban': [selectedText.isNotEmpty ? selectedText : letter],
        'teks': selectedText,
        'pilihan': letter,
      });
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
        _selected = _current.correctIndex;
        _confirmed = true;
      } else {
        _selected = null;
        _confirmed = false;
      }
    });
  }

  Future<void> _submitJawaban() async {
    setState(() => _isSubmitting = true);

    try {
      final result = await QuizService.submitQuiz(
        materiId: widget.module.materiId,
        jawaban: _jawabanList,
      );

      setState(() {
        _submitResult = result;
        _correctCount = result.hasilPerSoal.where((h) => h.benar).length;
        _mode = _ViewMode.result;
        _isSubmitting = false;
      });
    } on ApiException catch (e) {
      setState(() => _isSubmitting = false);
      if (!mounted) return;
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
        _selected = _current.correctIndex;
        _confirmed = true;
      }
    });
  }

  void _restart() {
    _jawabanList.clear();
    setState(() {
      _index = 0;
      _selected = null;
      _confirmed = false;
      _correctCount = 0;
      _submitResult = null;
      _mode = _ViewMode.attempt;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.slate50,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            if (_mode == _ViewMode.attempt) _buildProgressBar(),
            Expanded(
              child: _mode == _ViewMode.result ? _buildResultView() : _buildQuestionView(),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------- Top bar ----------------
  Widget _buildTopBar() {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.slate200)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: AppColors.slate700),
                tooltip: 'Tutup Kuis',
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  widget.reviewMode ? 'Pembahasan: ${widget.module.title}' : widget.module.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                ),
              ),
              if (_mode == _ViewMode.attempt)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.slate100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Soal ${_index + 1}/${_questions.length}',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.slate700,
                    ),
                  ),
                ),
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
        backgroundColor: AppColors.slate200,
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
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.slate200),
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
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryBlue.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Pertanyaan ${_index + 1} dari ${_questions.length}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryBlue,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.slate100,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${_current.poin} Poin',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.slate600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _current.prompt,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                              height: 1.45,
                            ),
                          ),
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

                    const SizedBox(height: 16),
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        'Pilihan Jawaban:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.slate500,
                        ),
                      ),
                    ),

                    // Options
                    ...List.generate(_current.options.length, (i) => _optionTile(i)),

                    // Explanation Box: HANYA DITAMPILKAN JIKA GURU MENGISI PENJELASAN
                    if (_confirmed && _current.hasExplanation) ...[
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

  Widget _optionTile(int i) {
    final letter = String.fromCharCode(65 + i); // A, B, C, D, E
    final isSelected = _selected == i;
    final isCorrect = i == _current.correctIndex;

    Color borderColor = AppColors.slate200;
    Color bgColor = Colors.white;
    Color textColor = AppColors.slate800;
    Color badgeBg = AppColors.slate100;
    Color badgeFg = AppColors.slate700;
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
        textColor = AppColors.slate400;
        badgeBg = AppColors.slate50;
        badgeFg = AppColors.slate400;
      }
    } else if (isSelected) {
      borderColor = AppColors.primaryBlue;
      bgColor = const Color(0xFFF0F9FF);
      textColor = const Color(0xFF0369A1);
      badgeBg = AppColors.primaryBlue;
      badgeFg = Colors.white;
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
            duration: const Duration(milliseconds: 180),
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
                  duration: const Duration(milliseconds: 180),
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
                  child: Text(
                    _current.options[i],
                    style: TextStyle(
                      fontSize: 14.5,
                      color: textColor,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      height: 1.35,
                    ),
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 10),
                  Icon(trailingIcon, size: 22, color: trailingColor),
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

    final isCorrect = _selected == _current.correctIndex;
    final accent = isCorrect ? AppColors.emerald500 : const Color(0xFFF59E0B);
    final bg = isCorrect ? const Color(0xFFF0FDF4) : const Color(0xFFFFFBEB);
    final border = isCorrect ? const Color(0xFFBBF7D0) : const Color(0xFFFDE68A);
    final titleColor = isCorrect ? const Color(0xFF166534) : const Color(0xFF92400E);
    final bodyColor = isCorrect ? const Color(0xFF14532D) : const Color(0xFF78350F);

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
                isCorrect ? Icons.check_circle_outline_rounded : Icons.lightbulb_outline_rounded,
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
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: bodyColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppColors.slate200)),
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
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        side: const BorderSide(color: AppColors.slate300),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Icon(Icons.arrow_back, size: 20, color: AppColors.slate600),
                    ),
                  ),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _primaryButtonAction(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _confirmed
                            ? (_selected == _current.correctIndex ? AppColors.emerald600 : AppColors.primaryBlue)
                            : AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.slate200,
                        disabledForegroundColor: AppColors.slate400,
                        elevation: _selected != null ? 2 : 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _primaryButtonLabel(),
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                ),
                                if (_confirmed || widget.reviewMode) ...[
                                  const SizedBox(width: 8),
                                  const Icon(Icons.arrow_forward_rounded, size: 18),
                                ],
                              ],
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
    if (!_confirmed) return _selected == null ? null : _confirmAnswer;
    return _goNext;
  }

  String _primaryButtonLabel() {
    if (widget.reviewMode) return _isLast ? 'Selesai' : 'Lanjut Pembahasan';
    if (!_confirmed) return 'Konfirmasi Jawaban';
    return _isLast ? 'Lihat Hasil' : 'Lanjut ke Soal Berikutnya';
  }

  // ---------------- Result view ----------------
  Widget _buildResultView() {
    final scorePercent = _submitResult?.nilaiAkhir ?? ((_correctCount / _questions.length) * 100).round();
    final passed = _submitResult?.lulus ?? (scorePercent >= widget.module.kkmPercent);
    final pesan = _submitResult?.pesan ?? (passed ? 'Selamat! Anda telah berhasil menyelesaikan kuis ini.' : 'Jangan berkecil hati, pelajari kembali materi dan coba lagi.');

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.slate200),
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
                    color: passed ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB),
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
                        color: passed ? AppColors.emerald700 : AppColors.amber800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  passed ? 'Kuis Tuntas! 🎉' : 'Belum Mencapai KKM',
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
                    color: AppColors.slate500,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),

                // Stat Breakdown
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.slate50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.slate200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          const Text('Benar', style: TextStyle(fontSize: 11, color: AppColors.slate500)),
                          const SizedBox(height: 2),
                          Text('$_correctCount', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.emerald700)),
                        ],
                      ),
                      Container(width: 1, height: 28, color: AppColors.slate200),
                      Column(
                        children: [
                          const Text('Salah', style: TextStyle(fontSize: 11, color: AppColors.slate500)),
                          const SizedBox(height: 2),
                          Text('${_questions.length - _correctCount}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.rose500)),
                        ],
                      ),
                      Container(width: 1, height: 28, color: AppColors.slate200),
                      Column(
                        children: [
                          const Text('KKM', style: TextStyle(fontSize: 11, color: AppColors.slate500)),
                          const SizedBox(height: 2),
                          Text('${widget.module.kkmPercent}%', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.slate800)),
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
                    label: const Text('Ulangi Kuis', style: TextStyle(fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: widget.module.accentColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Kembali ke Daftar Kuis', style: TextStyle(fontWeight: FontWeight.w600)),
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
