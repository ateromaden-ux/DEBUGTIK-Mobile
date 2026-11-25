import 'package:flutter/material.dart';

import '../models/learning_module.dart';
import '../models/materi_attachment.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../widgets/category_pills.dart';
import '../widgets/greeting_section.dart';
import '../widgets/main_scaffold.dart';
import '../widgets/module_card.dart';
import '../widgets/module_search_bar.dart';
import '../widgets/animated_fab.dart';
import '../theme/app_colors.dart';
import 'reader_page.dart';



/// Halaman Dashboard/Home (tab index 0 "Modul").
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _selectedCategory = 'all';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  List<LearningModule> _allModules = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadModules();
  }

  Future<void> _loadModules() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await AuthService.getToken();
      final response = await ApiService.get('/materi', token: token);
      
      final data = response['data'] as List<dynamic>;
      final modules = data.map((json) => LearningModule.fromJson(json as Map<String, dynamic>)).toList();

      setState(() {
        _allModules = modules;
        _isLoading = false;
      });
    } catch (e) {
      // Tampilkan error — jangan pakai data offline secara diam-diam
      setState(() {
        _isLoading = false;
        _errorMessage = e is ApiException
            ? e.message
            : 'Terjadi kesalahan. Periksa koneksi internet Anda.';
      });
    }
  }

  List<LearningModule> get _filteredModules {
    return _allModules.where((m) {
      final matchCat = _selectedCategory == 'all' || m.category == _selectedCategory;
      final matchKeyword =
          _searchQuery.isEmpty || m.searchHaystack.contains(_searchQuery.toLowerCase());
      return matchCat && matchKeyword;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openModuleDirectly(LearningModule m) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 16,
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.primaryBlue,
                ),
              ),
              SizedBox(width: 16),
              Text(
                'Membuka modul...',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.slate800,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      final token = await AuthService.getToken();
      final res = await ApiService.get('/materi/${m.id}', token: token);
      final data = res['data'] as Map<String, dynamic>?;

      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop(); // dismiss dialog

      if (data != null) {
        final rawAttachments = data['attachments'] as List<dynamic>? ?? [];
        final parsed = rawAttachments
            .map((e) => MateriAttachment.fromJson(e as Map<String, dynamic>))
            .where((att) => att.isPdf)
            .toList();

        if (parsed.isNotEmpty) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ReaderPage(
                materiId: m.id,
                materiTitle: m.title,
                initialAttachment: parsed.first,
                attachments: parsed,
              ),
            ),
          ).then((_) {
            _loadModules();
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Guru belum mengunggah dokumen PDF untuk modul ini.'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.amber500,
            ),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka modul: $e'),
          backgroundColor: AppColors.rose500,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final modules = _filteredModules;

    return MainScaffold(
      currentIndex: 0,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.red),
                        const SizedBox(height: 16),
                        Text(_errorMessage!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadModules,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    const GreetingSection(),
                    const SizedBox(height: 20),
                    ModuleSearchBar(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _searchQuery = v.trim()),
                    ),
                    const SizedBox(height: 16),
                    CategoryPills(
                      selectedValue: _selectedCategory,
                      onSelected: (v) => setState(() => _selectedCategory = v),
                    ),
                    const SizedBox(height: 14),
                    if (modules.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text('Tidak ada modul ditemukan', style: TextStyle(color: Colors.grey, fontSize: 13)),
                        ),
                      )
                    else
                      ...modules.asMap().entries.map(
                        (entry) {
                          final idx = entry.key;
                          final m = entry.value;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: ModuleCard(
                              module: m,
                              index: idx,
                              onTap: () => _openModuleDirectly(m),
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 8),
                  ],
                ),
      floatingActionButton: AnimatedFAB(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.white,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (context) {
              return Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.lightbulb, color: Colors.amber, size: 24),
                        SizedBox(width: 8),
                        Text(
                          'Tips Coding Pemula',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '1. Selalu periksa tag buka dan tutup (<p>...</p>) agar struktur HTML tidak rusak.\n'
                      '2. Perhatikan huruf kapital/kecil (case-sensitive) pada penulisan sintaks.\n'
                      '3. Gunakan fitur console.log() atau print() untuk melacak error (debugging).',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF475569),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF006194),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Mengerti'),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        icon: Icons.lightbulb_outline,
        label: 'Tips Coding',
      ),
    );
  }
}
