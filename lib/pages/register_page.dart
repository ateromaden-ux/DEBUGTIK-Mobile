import 'package:flutter/material.dart';

import '../widgets/auth_header.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import 'login_page.dart';
import 'home_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();
  final TextEditingController kelasController = TextEditingController();
  final TextEditingController noHpController = TextEditingController();
  bool isPasswordVisible = false;
  bool isConfirmPasswordVisible = false;
  bool isLoading = false;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    kelasController.dispose();
    noHpController.dispose();
    super.dispose();
  }

  Future<void> _triggerRegister() async {
    // Validasi input
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;
    final kelas = kelasController.text.trim();
    final noHp = noHpController.text.trim();

    if (name.isEmpty) {
      _showError('Nama lengkap wajib diisi.');
      return;
    }
    if (email.isEmpty) {
      _showError('Email wajib diisi.');
      return;
    }
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(email)) {
      _showError('Format email tidak valid.');
      return;
    }
    if (password.isEmpty) {
      _showError('Kata sandi wajib diisi.');
      return;
    }
    if (password.length < 8) {
      _showError('Kata sandi minimal 8 karakter.');
      return;
    }
    if (confirmPassword.isEmpty) {
      _showError('Konfirmasi kata sandi wajib diisi.');
      return;
    }
    if (password != confirmPassword) {
      _showError('Kata sandi dan konfirmasi tidak cocok.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final user = await AuthService.registerWithApi(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: confirmPassword,
        kelas: kelas.isNotEmpty ? kelas : null,
        noHp: noHp.isNotEmpty ? noHp : null,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Registrasi berhasil! Selamat datang, ${user.name}!'),
          backgroundColor: Theme.of(context).colorScheme.tertiary,
          duration: const Duration(seconds: 3),
        ),
      );

      // Langsung masuk ke dashboard siswa (HomePage)
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomePage()),
        (route) => false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      // Tampilkan pesan error dari server
      String errorMsg = e.message;
      if (e.errors != null) {
        final allErrors = e.errors!.values
            .expand((v) => v is List ? v : [v])
            .join('\n');
        if (allErrors.isNotEmpty) {
          errorMsg = allErrors;
        }
      }
      _showError(errorMsg);
    } catch (e) {
      if (!mounted) return;
      _showError('Terjadi kesalahan. Silakan coba lagi.');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      body: Stack(
        children: [
          const Positioned.fill(child: LightBackgroundBubbles()),
          SingleChildScrollView(
            child: Column(
              children: [
                const AuthHeader(height: 200, subtitle: 'REGISTRASI SISWA'),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Transform.translate(
                        offset: const Offset(0, -32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Card(
                              elevation: 1,
                              shadowColor: scheme.shadow.withValues(alpha: 0.1),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              color: scheme.surfaceContainerLow,
                              child: Padding(
                                padding: const EdgeInsets.all(24.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Daftar Akun Siswa',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Silakan lengkapi data untuk mendaftar akun baru.',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 24),

                                    // Nama Lengkap
                                    _buildLabel('Nama Lengkap'),
                                    const SizedBox(height: 8),
                                    _buildTextField(
                                      controller: nameController,
                                      hint: 'Nama Lengkap',
                                      icon: Icons.person_outline,
                                    ),
                                    const SizedBox(height: 16),

                                    // Email
                                    _buildLabel('Email'),
                                    const SizedBox(height: 8),
                                    _buildTextField(
                                      controller: emailController,
                                      hint: 'Email',
                                      icon: Icons.email_outlined,
                                      keyboardType: TextInputType.emailAddress,
                                    ),
                                    const SizedBox(height: 16),

                                    // Kelas (optional)
                                    _buildLabel('Kelas (Opsional)'),
                                    const SizedBox(height: 8),
                                    _buildTextField(
                                      controller: kelasController,
                                      hint: 'Contoh: XII RPL 1',
                                      icon: Icons.school_outlined,
                                    ),
                                    const SizedBox(height: 16),

                                    // No. HP (optional)
                                    _buildLabel('No. HP (Opsional)'),
                                    const SizedBox(height: 8),
                                    _buildTextField(
                                      controller: noHpController,
                                      hint: 'Contoh: 08123456789',
                                      icon: Icons.phone_outlined,
                                      keyboardType: TextInputType.phone,
                                    ),
                                    const SizedBox(height: 16),

                                    // Kata Sandi
                                    _buildLabel('Kata Sandi'),
                                    const SizedBox(height: 8),
                                    _buildTextField(
                                      controller: passwordController,
                                      hint: 'Minimal 8 karakter',
                                      icon: Icons.lock_outline,
                                      isPassword: true,
                                      isPasswordVisible: isPasswordVisible,
                                      onToggleVisibility: () => setState(
                                        () => isPasswordVisible =
                                            !isPasswordVisible,
                                      ),
                                    ),
                                    const SizedBox(height: 16),

                                    // Konfirmasi Kata Sandi
                                    _buildLabel('Konfirmasi Kata Sandi'),
                                    const SizedBox(height: 8),
                                    _buildTextField(
                                      controller: confirmPasswordController,
                                      hint: 'Ulangi kata sandi',
                                      icon: Icons.lock_outline,
                                      isPassword: true,
                                      isPasswordVisible:
                                          isConfirmPasswordVisible,
                                      onToggleVisibility: () => setState(
                                        () => isConfirmPasswordVisible =
                                            !isConfirmPasswordVisible,
                                      ),
                                    ),
                                    const SizedBox(height: 24),

                                    // Tombol Daftar
                                    SizedBox(
                                      width: double.infinity,
                                      height: 50,
                                      child: ElevatedButton(
                                        onPressed: isLoading
                                            ? null
                                            : _triggerRegister,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: scheme.primary,
                                          foregroundColor: scheme.onPrimary,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          elevation: 0,
                                          disabledBackgroundColor: scheme
                                              .primary
                                              .withValues(alpha: 0.6),
                                        ),
                                        child: isLoading
                                            ? SizedBox(
                                                width: 24,
                                                height: 24,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2.5,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                        Color
                                                      >(scheme.onPrimary),
                                                ),
                                              )
                                            : const Text(
                                                'Daftar',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Sudah punya akun? ',
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const LoginPage(),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    'Masuk',
                                    style: TextStyle(
                                      color: scheme.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    bool isPasswordVisible = false,
    VoidCallback? onToggleVisibility,
    TextInputType? keyboardType,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      obscureText: isPassword && !isPasswordVisible,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 14),
        prefixIcon: Icon(icon, color: scheme.onSurfaceVariant, size: 20),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  isPasswordVisible ? Icons.visibility_off : Icons.visibility,
                  color: scheme.onSurfaceVariant,
                  size: 20,
                ),
                onPressed: onToggleVisibility,
              )
            : null,
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
    );
  }
}
