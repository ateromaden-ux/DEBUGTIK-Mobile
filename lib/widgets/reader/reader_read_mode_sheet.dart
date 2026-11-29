import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/app_colors.dart';

enum ReaderThemeMode { light, sepia, dark }

/// Bottom sheet pemilih mode baca.
/// Memanggil [onModeChanged] saat user memilih mode baru dan
/// otomatis menyimpan pilihan ke SharedPreferences.
class ReaderReadModeSheet extends StatefulWidget {
  final ReaderThemeMode current;
  final ValueChanged<ReaderThemeMode> onModeChanged;

  const ReaderReadModeSheet({
    super.key,
    required this.current,
    required this.onModeChanged,
  });

  @override
  State<ReaderReadModeSheet> createState() => _ReaderReadModeSheetState();
}

class _ReaderReadModeSheetState extends State<ReaderReadModeSheet> {
  late ReaderThemeMode _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.current;
  }

  Future<void> _pick(ReaderThemeMode mode) async {
    setState(() => _selected = mode);
    widget.onModeChanged(mode);

    // Persist pilihan
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('reader_theme_mode', mode.index);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.readerBorder,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Mode Baca',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.slate800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pilih tampilan yang nyaman untuk membaca.',
            style: TextStyle(fontSize: 12, color: AppColors.slate500),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _ModeOption(
                label: 'Terang',
                icon: Icons.wb_sunny_outlined,
                bgColor: const Color(0xFFF8FAFC),
                textColor: AppColors.slate800,
                borderColor: AppColors.readerBorder,
                selected: _selected == ReaderThemeMode.light,
                onTap: () => _pick(ReaderThemeMode.light),
              ),
              const SizedBox(width: 10),
              _ModeOption(
                label: 'Sepia',
                icon: Icons.menu_book_rounded,
                bgColor: const Color(0xFFFBF0D9),
                textColor: const Color(0xFF5F4B32),
                borderColor: const Color(0xFFD4B896),
                selected: _selected == ReaderThemeMode.sepia,
                onTap: () => _pick(ReaderThemeMode.sepia),
              ),
              const SizedBox(width: 10),
              _ModeOption(
                label: 'Gelap',
                icon: Icons.dark_mode_outlined,
                bgColor: const Color(0xFF1A2332),
                textColor: Colors.white,
                borderColor: const Color(0xFF334155),
                selected: _selected == ReaderThemeMode.dark,
                onTap: () => _pick(ReaderThemeMode.dark),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color bgColor;
  final Color textColor;
  final Color borderColor;
  final bool selected;
  final VoidCallback onTap;

  const _ModeOption({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.textColor,
    required this.borderColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.readerAccent : borderColor,
              width: selected ? 2 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.readerAccent.withValues(alpha: 0.15),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : [],
          ),
          child: Column(
            children: [
              Icon(icon, color: textColor, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              if (selected) ...[
                const SizedBox(height: 4),
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.readerAccent,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
