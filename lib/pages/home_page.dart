import 'package:flutter/material.dart';

import '../models/learning_module.dart';
import '../models/materi_attachment.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/offline_cache_service.dart';
import '../widgets/category_pills.dart';
import '../widgets/greeting_section.dart';
import '../widgets/main_scaffold.dart';
import '../widgets/module_card.dart';
import '../theme/app_colors.dart';
import 'open_materi_attachment.dart';

/// Halaman Dashboard/Home (tab index 0 "Modul").
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _selectedCategory = 'all';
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
      if (!mounted) return;

      final data = response['data'] as List<dynamic>;
      final modules = data
          .map((json) => LearningModule.fromJson(json as Map<String, dynamic>))
          .toList();
      await OfflineCacheService.cacheMateriList(data);

      setState(() {
        _allModules = modules;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final cached = await OfflineCacheService.getCachedMateri();
      if (!mounted) return;
      if (cached != null && cached.isNotEmpty) {
        final modules = cached
            .map((json) => LearningModule.fromJson(json))
            .toList();
        setState(() {
          _allModules = modules;
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Menampilkan materi dari cache offline'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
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
      final matchCat =
          _selectedCategory == 'all' || m.category == _selectedCategory;
      return matchCat;
    }).toList();
  }

  Future<void> _openModuleDirectly(LearningModule m) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: scheme.shadow.withValues(alpha: 0.15),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  'Membuka modul...',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
            .where((att) => att.isViewable)
            .toList();

        if (parsed.isNotEmpty) {
          openMateriAttachment(
            context,
            materiId: m.id,
            materiTitle: m.title,
            initialAttachment: parsed.first,
            attachments: parsed,
          ).then((_) {
            _loadModules();
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Belum ada materi PDF, PNG/JPG, atau DOCX untuk modul ini.',
              ),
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
      onRefresh: _loadModules,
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
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 48,
                            color: Colors.red,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.red),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadModules,
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ]
            : [
                const GreetingSection(),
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
                      child: Text(
                        'Tidak ada modul ditemukan',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: modules.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 204,
                        ),
                    itemBuilder: (context, index) {
                      final module = modules[index];
                      return ModuleCard(
                        module: module,
                        index: index,
                        compact: true,
                        onTap: () => _openModuleDirectly(module),
                      );
                    },
                  ),
                const SizedBox(height: 8),
              ],
      ),
    );
  }
}
