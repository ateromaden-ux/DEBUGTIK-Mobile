import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';

/// Data guru dari API.
class GuruInfo {
  final int id;
  final String name;
  final String mataPelajaran;

  const GuruInfo({required this.id, required this.name, required this.mataPelajaran});

  factory GuruInfo.fromJson(Map<String, dynamic> json) => GuruInfo(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        mataPelajaran: json['mata_pelajaran'] as String? ?? '',
      );
}

/// Data rekap kuis dari API.
class QuizRekapData {
  final double skorRerata;
  final int tuntasKuis;
  final int totalKuis;
  final int hariStreak;
  final List<GuruInfo> guruList;

  const QuizRekapData({
    required this.skorRerata,
    required this.tuntasKuis,
    required this.totalKuis,
    required this.hariStreak,
    required this.guruList,
  });

  factory QuizRekapData.fromJson(Map<String, dynamic> json) => QuizRekapData(
        skorRerata: (json['skor_rerata'] as num?)?.toDouble() ?? 0,
        tuntasKuis: json['tuntas_kuis'] as int? ?? 0,
        totalKuis: json['total_kuis'] as int? ?? 0,
        hariStreak: json['hari_streak'] as int? ?? 0,
        guruList: (json['guru_list'] as List<dynamic>?)
                ?.map((e) => GuruInfo.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );
}

/// Kartu ringkasan kuis dengan dropdown pemilihan guru.
/// Tanpa LIVE SYNC, tanpa semester, tanpa "Sinkron dengan".
class QuizSummaryCard extends StatefulWidget {
  const QuizSummaryCard({super.key});

  @override
  State<QuizSummaryCard> createState() => QuizSummaryCardState();
}

class QuizSummaryCardState extends State<QuizSummaryCard> {
  QuizRekapData? _data;
  bool _isLoading = true;

  /// null = Semua Guru, int = guru_id tertentu
  int? _selectedGuruId;

  @override
  void initState() {
    super.initState();
    fetchRekap();
  }

  Future<void> fetchRekap() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final token = await AuthService.getToken();
      final queryParam = _selectedGuruId != null ? '?guru_id=$_selectedGuruId' : '';
      final res = await ApiService.get('/kuis/rekap$queryParam', token: token);
      final data = res['data'] as Map<String, dynamic>;

      if (mounted) {
        setState(() {
          _data = QuizRekapData.fromJson(data);
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          // Fallback: tampilkan data default kosong
          _data = const QuizRekapData(
            skorRerata: 0,
            tuntasKuis: 0,
            totalKuis: 0,
            hariStreak: 0,
            guruList: [],
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6)],
        ),
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }

    final data = _data!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Banner Rapor
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.slate100,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 4)],
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: AppColors.sky600, borderRadius: BorderRadius.circular(8)),
                child: const Icon(Icons.verified, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Kuis Terkoneksi Rapor Siswa',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate900),
                        overflow: TextOverflow.ellipsis),
                    Text('Nilai otomatis dikonversi ke Nilai Formatif TIK',
                        style: TextStyle(fontSize: 11, color: AppColors.slate500), overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              const Icon(Icons.cloud_done, color: AppColors.slate500),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Ringkasan kuis
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 6)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Kuis & Asesmen Mandiri',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.slate900)),
              const SizedBox(height: 10),
              // Dropdown pemilihan guru
              if (data.guruList.isNotEmpty) ...[
                _buildGuruDropdown(data.guruList),
                const SizedBox(height: 12),
              ],
              // 3 Metrik
              Row(
                children: [
                  Expanded(child: _metric(data.skorRerata.toStringAsFixed(1), 'Skor Rerata', AppColors.sky600)),
                  Expanded(child: _metric('${data.tuntasKuis}/${data.totalKuis}', 'Tuntas Kuis', AppColors.emerald700)),
                  Expanded(child: _streakMetric(data.hariStreak)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGuruDropdown(List<GuruInfo> guruList) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.slate50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.slate200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int?>(
          value: _selectedGuruId,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.slate500),
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate800),
          borderRadius: BorderRadius.circular(12),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Row(
                children: [
                  Icon(Icons.people_rounded, size: 16, color: AppColors.sky600),
                  SizedBox(width: 8),
                  Text('Rekap Semua Guru', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate800)),
                ],
              ),
            ),
            ...guruList.map(
              (guru) => DropdownMenuItem<int?>(
                value: guru.id,
                child: Row(
                  children: [
                    const Icon(Icons.person_rounded, size: 16, color: AppColors.sky600),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        guru.name,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate800),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          onChanged: (value) {
            setState(() => _selectedGuruId = value);
            fetchRekap();
          },
        ),
      ),
    );
  }

  Widget _metric(String value, String label, Color color) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(10)),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: AppColors.slate500)),
        ],
      ),
    );
  }

  Widget _streakMetric(int streakDays) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(color: AppColors.slate50, borderRadius: BorderRadius.circular(10)),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.local_fire_department, size: 16, color: Color(0xFF39B8FD)),
              const SizedBox(width: 3),
              Text('$streakDays', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.slate900)),
            ],
          ),
          const SizedBox(height: 2),
          const Text('Hari Streak', style: TextStyle(fontSize: 10, color: AppColors.slate500)),
        ],
      ),
    );
  }
}
