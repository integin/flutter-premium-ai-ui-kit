import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:ui';
import '../../../../core/services/profile_service.dart';
import '../../../../core/extensions/context_extensions.dart';

/// Giriş Sayfası
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final ProfileService _profileService = ProfileService();
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _profileService.addListener(_onProfileChanged);
  }

  @override
  void dispose() {
    _profileService.removeListener(_onProfileChanged);
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onProfileChanged() {
    if (mounted) {
      setState(() {});

      // Giriş başarılı ise geri dön
      if (_profileService.isLoggedIn) {
        // Navigator işlemlerini frame sonrasına ertele (assertion hatasını önler)
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            // Tüm sayfaları kapat ve ana sayfaya dön
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        });
      }
    }
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await _profileService.signIn(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.localizeAuthError(_profileService.errorMessage)
                    .isNotEmpty
                ? context.localizeAuthError(_profileService.errorMessage)
                : context.l10n.error_loginFailed,
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: const Color(0xFFE57373),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(20),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Arka plan
          Positioned.fill(
            child: Image.asset(
              'assets/images/background.png',
              fit: BoxFit.cover,
            ),
          ),

          // İçerik
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Üst Bar
                  _buildTopBar(context),

                  const SizedBox(height: 40),

                  // İkon
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4A574).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.login_rounded,
                      size: 48,
                      color: Color(0xFFD4A574),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Başlık
                  Text(
                    context.l10n.auth_loginTitle,
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF5D4037),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    context.l10n.auth_loginSubtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: const Color(0xFF8D6E63),
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Form
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        // E-posta
                        _buildTextField(
                          controller: _emailController,
                          label: context.l10n.auth_emailLabel,
                          hint: context.l10n.auth_emailHint,
                          icon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return context.l10n.auth_emailRequired;
                            }
                            if (!value.contains('@')) {
                              return context.l10n.auth_emailInvalid;
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 16),

                        // Şifre
                        _buildTextField(
                          controller: _passwordController,
                          label: context.l10n.auth_passwordLabel,
                          hint: context.l10n.auth_passwordHint,
                          icon: Icons.lock_outline_rounded,
                          obscureText: _obscurePassword,
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: const Color(0xFF8D6E63),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return context.l10n.auth_passwordRequired;
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 32),

                        // Giriş Butonu
                        _buildPrimaryButton(
                          text: _profileService.isLoading
                              ? context.l10n.auth_loggingIn
                              : context.l10n.button_login,
                          onTap: _profileService.isLoading
                              ? null
                              : _handleLogin,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Row(
      children: [
        // Geri Butonu
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.4),
                    width: 1,
                  ),
                ),
                child: const Center(
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: Color(0xFF5D4037),
                    size: 24,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD4A574).withValues(alpha: 0.2),
        ),
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        validator: validator,
        style: GoogleFonts.poppins(color: const Color(0xFF5D4037)),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: GoogleFonts.poppins(color: const Color(0xFF8D6E63)),
          hintStyle: GoogleFonts.poppins(
            color: const Color(0xFF8D6E63).withValues(alpha: 0.5),
          ),
          prefixIcon: Icon(icon, color: const Color(0xFFD4A574)),
          suffixIcon: suffixIcon,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
          errorStyle: GoogleFonts.poppins(
            fontSize: 12,
            color: const Color(0xFFE57373),
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryButton({required String text, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: onTap != null
              ? const LinearGradient(
                  colors: [Color(0xFFD4A574), Color(0xFFE8A87C)],
                )
              : null,
          color: onTap == null
              ? const Color(0xFFD4A574).withValues(alpha: 0.5)
              : null,
          borderRadius: BorderRadius.circular(16),
          boxShadow: onTap != null
              ? [
                  BoxShadow(
                    color: const Color(0xFFD4A574).withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: _profileService.isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Text(
                  text,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    );
  }
}
