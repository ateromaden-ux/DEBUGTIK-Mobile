import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../config/app_config.dart';
import '../widgets/auth_header.dart';
import '../widgets/google_sign_in_web_button_stub.dart'
    if (dart.library.js_interop) '../widgets/google_sign_in_web_button_web.dart'
    as google_web_button;
import 'register_page.dart';
import 'forgot_password_page.dart';
import 'home_page.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool isPasswordVisible = false;
  bool isLoading = false;
  bool isGoogleLoading = false;
  bool _googleWebReady = false;
  bool _googleWebInitializationFailed = false;
  StreamSubscription<GoogleSignInAuthenticationEvent>?
  _googleAuthenticationSubscription;
  static Future<void>? _googleSignInInitialization;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) unawaited(_prepareGoogleSignInForWeb());
  }

  @override
  void dispose() {
    unawaited(
      _googleAuthenticationSubscription?.cancel() ?? Future<void>.value(),
    );
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> triggerLogin() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showSnackBar('Email dan kata sandi wajib diisi.', isError: true);
      return;
    }

    setState(() => isLoading = true);
    try {
      final user = await AuthService.loginWithApi(email, password);
      if (!mounted) return;

      _showSnackBar('Berhasil masuk! Halo, ${user.name}!', isError: false);

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomePage()),
        (route) => false,
      );
    } on ApiException catch (e) {
      setState(() => isLoading = false);
      _showSnackBar(
        e.statusCode == 401 ? 'Email atau kata sandi salah.' : e.message,
        isError: true,
      );
    } catch (e) {
      setState(() => isLoading = false);
      _showSnackBar('Terjadi kesalahan. Coba lagi.', isError: true);
    }
  }

  Future<void> triggerGoogleLogin() async {
    if (isLoading || isGoogleLoading) return;

    setState(() => isGoogleLoading = true);

    try {
      await _ensureGoogleSignInInitialized();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const ApiException(
          statusCode: 0,
          message: 'Login Google tidak tersedia pada platform ini.',
        );
      }

      final account = await GoogleSignIn.instance.authenticate();
      await _loginWithGoogleAccount(account);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      if (!mounted) return;
      _showSnackBar(_googleSignInErrorMessage(e), isError: true);
    } on ApiException catch (e) {
      if (!mounted) return;
      _showSnackBar(e.message, isError: true);
    } catch (e) {
      debugPrint('Google sign-in failed: $e');
      if (!mounted) return;
      _showSnackBar(_googleSignInErrorMessage(e), isError: true);
    } finally {
      if (mounted) {
        setState(() => isGoogleLoading = false);
      }
    }
  }

  Future<void> _ensureGoogleSignInInitialized() {
    return _googleSignInInitialization ??= GoogleSignIn.instance.initialize(
      clientId: kIsWeb ? AppConfig.googleServerClientId : null,
      serverClientId: kIsWeb ? null : AppConfig.googleServerClientId,
    );
  }

  Future<void> _prepareGoogleSignInForWeb() async {
    try {
      await _ensureGoogleSignInInitialized();
      if (!mounted) return;

      _googleAuthenticationSubscription = GoogleSignIn
          .instance
          .authenticationEvents
          .listen(
            _handleGoogleAuthenticationEvent,
            onError: (Object error) {
              debugPrint('Google web sign-in failed: $error');
              if (mounted) {
                _showSnackBar(_googleSignInErrorMessage(error), isError: true);
              }
            },
          );
      setState(() => _googleWebReady = true);
    } catch (error) {
      debugPrint('Google web sign-in initialization failed: $error');
      if (!mounted) return;
      setState(() => _googleWebInitializationFailed = true);
      _showSnackBar(_googleSignInErrorMessage(error), isError: true);
    }
  }

  void _handleGoogleAuthenticationEvent(GoogleSignInAuthenticationEvent event) {
    if (event is! GoogleSignInAuthenticationEventSignIn) return;
    unawaited(_loginWithGoogleAccount(event.user));
  }

  Future<void> _loginWithGoogleAccount(GoogleSignInAccount account) async {
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      _showSnackBar('Google tidak mengirimkan token login.', isError: true);
      return;
    }

    if (isLoading) return;
    setState(() => isLoading = true);

    try {
      final user = await AuthService.loginWithGoogleIdToken(idToken);
      if (!mounted) return;

      _showSnackBar('Berhasil masuk! Halo, ${user.name}!', isError: false);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomePage()),
        (route) => false,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      _showSnackBar(e.message, isError: true);
    } catch (e) {
      debugPrint('Google API login failed: $e');
      if (!mounted) return;
      _showSnackBar(
        'Tidak dapat login dengan Google. Periksa koneksi lalu coba lagi.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  String _googleSignInErrorMessage(Object error) {
    if (error is StateError &&
        error.message.toString().contains('init() has already been called')) {
      return 'Google Sign-In sudah terinisialisasi. Muat ulang aplikasi lalu coba lagi.';
    }
    if (error is GoogleSignInException &&
        error.code == GoogleSignInExceptionCode.clientConfigurationError) {
      return 'Konfigurasi Google belum siap. Periksa OAuth Client ID dan SHA-1 Android.';
    }
    if (error is GoogleSignInException) {
      return 'Login Google gagal. ${error.description ?? 'Coba lagi.'}';
    }
    return 'Tidak dapat login dengan Google. Periksa koneksi lalu coba lagi.';
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
          // Animasi gelembung melayang halus di latar belakang putih/terang
          const Positioned.fill(child: LightBackgroundBubbles()),
          SingleChildScrollView(
            child: Column(
              children: [
                const AuthHeader(height: 210),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Transform.translate(
                        offset: const Offset(0, -32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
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
                                      'Halo Siswa!',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Masuk ke Portal Sekolah Anda',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    _buildLabel('Email'),
                                    const SizedBox(height: 8),
                                    _buildTextField(
                                      controller: emailController,
                                      hint: 'Email',
                                      icon: Icons.email_outlined,
                                    ),
                                    const SizedBox(height: 16),
                                    _buildLabel('Kata Sandi'),
                                    const SizedBox(height: 8),
                                    _buildTextField(
                                      controller: passwordController,
                                      hint: 'Kata Sandi',
                                      icon: Icons.lock_outline,
                                      isPassword: true,
                                      isPasswordVisible: isPasswordVisible,
                                      onToggleVisibility: () => setState(
                                        () => isPasswordVisible =
                                            !isPasswordVisible,
                                      ),
                                    ),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  const ForgotPasswordPage(),
                                            ),
                                          );
                                        },
                                        child: Text(
                                          'Lupa kata sandi?',
                                          style: TextStyle(
                                            color: scheme.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 50,
                                      child: ElevatedButton(
                                        onPressed: isLoading
                                            ? null
                                            : triggerLogin,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: scheme.primary,
                                          foregroundColor: scheme.onPrimary,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          elevation: 0,
                                        ),
                                        child: isLoading && !isGoogleLoading
                                            ? CircularProgressIndicator(
                                                color: scheme.onPrimary,
                                              )
                                            : const Text(
                                                'Masuk',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 50,
                                      child: kIsWeb
                                          ? _googleWebInitializationFailed
                                                ? const Center(
                                                    child: Text(
                                                      'Google tidak siap. Muat ulang halaman.',
                                                      textAlign:
                                                          TextAlign.center,
                                                    ),
                                                  )
                                                : !_googleWebReady || isLoading
                                                ? const Center(
                                                    child:
                                                        CircularProgressIndicator(),
                                                  )
                                                : google_web_button
                                                      .buildGoogleSignInWebButton()
                                          : OutlinedButton(
                                              onPressed:
                                                  isLoading || isGoogleLoading
                                                  ? null
                                                  : triggerGoogleLogin,
                                              style: OutlinedButton.styleFrom(
                                                side: BorderSide(
                                                  color: scheme.outlineVariant,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                              ),
                                              child: isGoogleLoading
                                                  ? const CircularProgressIndicator()
                                                  : Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Container(
                                                          padding:
                                                              const EdgeInsets.all(
                                                                4,
                                                              ),
                                                          decoration: BoxDecoration(
                                                            color:
                                                                scheme.surface,
                                                            border: Border.all(
                                                              color: scheme
                                                                  .outlineVariant,
                                                            ),
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  4,
                                                                ),
                                                          ),
                                                          child: Text(
                                                            'G',
                                                            style: TextStyle(
                                                              color: scheme
                                                                  .primary,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              fontSize: 12,
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 12,
                                                        ),
                                                        Text(
                                                          'Masuk dengan Google',
                                                          style: TextStyle(
                                                            color: scheme
                                                                .onSurface,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                          ),
                                                        ),
                                                      ],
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
                                  'Belum punya akun? ',
                                  style: TextStyle(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const RegisterPage(),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    'Daftar',
                                    style: TextStyle(
                                      color: scheme.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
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
  }) {
    final scheme = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      obscureText: isPassword && !isPasswordVisible,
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
