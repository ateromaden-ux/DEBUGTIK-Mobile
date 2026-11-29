import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

import '../models/lab.dart';
import '../services/lab_service.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../widgets/code_editor_field.dart';
import '../widgets/main_scaffold.dart';
import '../widgets/segmented_control.dart';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';

const String _kDefaultHtml = '''
<h1>Halo, Siswa!</h1>
<p>Coba ubah kode HTML, CSS, atau JS di tab atas lalu tekan
<b>Jalankan</b> untuk lihat hasilnya di sini.</p>
<button id="btn">Klik Saya</button>
''';

const String _kDefaultCss = '''
body {
  font-family: sans-serif;
  padding: 16px;
  color: #0f172a;
}
h1 {
  color: #0284c7;
}
#btn {
  background: #0284c7;
  color: white;
  border: none;
  padding: 10px 16px;
  border-radius: 8px;
  font-size: 14px;
}
''';

const String _kDefaultJs = '''
document.getElementById("btn").addEventListener("click", function () {
  alert("Tombol berhasil diklik!");
});
''';

class LabTestPage extends StatefulWidget {
  final String? initialHtml;
  final String? initialCss;
  final String? initialJs;
  final String? materiId;
  final String? deskripsiInstruksi;

  const LabTestPage({
    super.key,
    this.initialHtml,
    this.initialCss,
    this.initialJs,
    this.materiId,
    this.deskripsiInstruksi,
  });

  @override
  State<LabTestPage> createState() => _LabTestPageState();
}

class _LabTestPageState extends State<LabTestPage> {
  late final TextEditingController _htmlController;
  late final TextEditingController _cssController;
  late final TextEditingController _jsController;
  InAppWebViewController? _webViewController;

  int _activeTab = 0;
  bool _isLoading = false;
  bool _isFetching = false;
  String? _deskripsi;
  String? _fetchError;
  LabSession? _labSession;

  @override
  void initState() {
    super.initState();
    _htmlController = TextEditingController(
      text: widget.initialHtml ?? _kDefaultHtml,
    );
    _cssController = TextEditingController(
      text: widget.initialCss ?? _kDefaultCss,
    );
    _jsController = TextEditingController(
      text: widget.initialJs ?? _kDefaultJs,
    );
    _deskripsi = widget.deskripsiInstruksi;

    if (widget.materiId != null && _deskripsi == null) {
      _fetchLabData();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => _runCode());
  }

  Future<void> _fetchLabData() async {
    setState(() {
      _isFetching = true;
      _fetchError = null;
    });
    try {
      final lab = await LabService.getLab(widget.materiId!);
      if (!mounted) return;
      setState(() {
        _labSession = lab;
        _deskripsi = lab.deskripsi;
        if (lab.kodeAwal.isNotEmpty) {
          _htmlController.text = lab.kodeAwal;
        }
        _isFetching = false;
      });
      _runCode();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _fetchError = e.message;
        _isFetching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _fetchError = 'Gagal memuat lab: $e';
        _isFetching = false;
      });
    }
  }

  Future<void> _submitLab() async {
    if (widget.materiId == null) return;
    setState(() => _isLoading = true);
    try {
      final result = await LabService.submitLab(
        materiId: widget.materiId!,
        kode: _htmlController.text,
      );

      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: Text(result.isCorrect ? '🎉 Berhasil!' : '❌ Belum Tepat'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(result.feedback),
                const SizedBox(height: 8),
                Text(
                  'Poin: ${result.poinDapat} / ${result.poinMax > 0 ? result.poinMax : (_labSession?.poinMax ?? '?')}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal submit: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _htmlController.dispose();
    _cssController.dispose();
    _jsController.dispose();
    super.dispose();
  }

  String _buildDocument() {
    return '''
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<style>${_cssController.text}</style>
</head>
<body>
${_htmlController.text}
<script>${_jsController.text}</script>
</body>
</html>
''';
  }

  void _runCode() {
    _webViewController?.loadData(data: _buildDocument());
    FocusScope.of(context).unfocus();
  }

  Future<void> _refreshLab() async {
    if (widget.materiId != null) {
      await _fetchLabData();
    } else {
      _runCode();
    }
  }

  void _resetCode() {
    setState(() {
      _htmlController.text = _labSession?.kodeAwal ?? _kDefaultHtml;
      _cssController.text = _kDefaultCss;
      _jsController.text = _kDefaultJs;
    });
    _runCode();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MainScaffold(
      currentIndex: 2,
      headerSubtitle: 'Lab Test',
      onRefresh: _refreshLab,
      body: _isFetching
          ? const SingleChildScrollView(
              physics: AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: 320,
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          : _fetchError != null
          ? SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: 320,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 48,
                          color: scheme.error,
                        ),
                        const SizedBox(height: 12),
                        Text(_fetchError!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _fetchLabData,
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _labSession?.judul ?? 'Lab Praktik',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (_deskripsi != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16, top: 8),
                          decoration: BoxDecoration(
                            color: scheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          child: Text(
                            _deskripsi!,
                            style: TextStyle(
                              fontSize: 13,
                              color: scheme.onSecondaryContainer,
                              height: 1.5,
                            ),
                          ),
                        )
                      else
                        Text(
                          'Cobalah Mengubah Code dibawah.',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      const SizedBox(height: 16),
                      SegmentedControl(
                        options: const [
                          SegmentedOption(
                            icon: Icons.html_outlined,
                            label: 'HTML',
                          ),
                          SegmentedOption(
                            icon: Icons.palette_outlined,
                            label: 'CSS',
                          ),
                          SegmentedOption(
                            icon: Icons.javascript_outlined,
                            label: 'JS',
                          ),
                        ],
                        selectedIndex: _activeTab,
                        onChanged: (i) => setState(() => _activeTab = i),
                      ),
                      const SizedBox(height: 12),
                      IndexedStack(
                        index: _activeTab,
                        children: [
                          CodeEditorField(
                            controller: _htmlController,
                            filename: 'index.html',
                            accent: AppColors.orange600,
                          ),
                          CodeEditorField(
                            controller: _cssController,
                            filename: 'style.css',
                            accent: scheme.primary,
                          ),
                          CodeEditorField(
                            controller: _jsController,
                            filename: 'script.js',
                            accent: AppColors.amber700,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 44,
                              child: ElevatedButton.icon(
                                onPressed: _isLoading ? null : _runCode,
                                icon: const Icon(Icons.play_arrow, size: 20),
                                label: const Text(
                                  'Jalankan',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: scheme.primary,
                                  foregroundColor: scheme.onPrimary,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (widget.materiId != null)
                            Expanded(
                              child: SizedBox(
                                height: 44,
                                child: ElevatedButton.icon(
                                  onPressed: _isLoading ? null : _submitLab,
                                  icon: _isLoading
                                      ? SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: scheme.onTertiary,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.check_circle_outline,
                                          size: 20,
                                        ),
                                  label: const Text(
                                    'Submit',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: scheme.tertiary,
                                    foregroundColor: scheme.onTertiary,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 44,
                            child: OutlinedButton(
                              onPressed: _resetCode,
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: scheme.outline),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                              ),
                              child: Icon(
                                Icons.refresh,
                                size: 18,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Icon(
                            Icons.visibility_outlined,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Live Preview',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 320,
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: scheme.outlineVariant),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InAppWebView(
                          initialData: InAppWebViewInitialData(
                            data: _buildDocument(),
                          ),
                          initialSettings: InAppWebViewSettings(
                            isInspectable: true,
                            javaScriptEnabled: true,
                            mixedContentMode:
                                MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
                            // Gunakan Virtual Display agar platform view
                            // tidak menyerap touch event di luar batasnya
                            useHybridComposition: false,
                          ),
                          // Empty gesture set: webview tidak mengklaim
                          // gesture secara eksklusif → bottom nav tetap bisa dipencet
                          gestureRecognizers:
                              const <Factory<OneSequenceGestureRecognizer>>{},
                          onWebViewCreated: (controller) {
                            _webViewController = controller;
                          },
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
