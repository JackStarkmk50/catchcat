import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _usernameController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_usernameController.text.trim().isEmpty) return;
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(flex: 2),

              // Title block
              Text(
                'JOIN\nTHE\nHUNT.',
                style: GoogleFonts.bebasNeue(
                  fontSize: 72,
                  color: AppColors.textPrimary,
                  letterSpacing: 4,
                  height: 0.95,
                ),
              )
                  .animate()
                  .slideX(begin: -0.3, duration: 600.ms, curve: Curves.easeOut)
                  .fadeIn(duration: 500.ms),

              const SizedBox(height: 8),

              Text(
                'cats are out there. go catch them.',
                style: GoogleFonts.nunito(
                  fontSize: 15,
                  color: AppColors.textMuted,
                  fontStyle: FontStyle.italic,
                ),
              ).animate(delay: 300.ms).fadeIn(duration: 500.ms),

              const Spacer(flex: 1),

              // Username field
              _buildTextField()
                  .animate(delay: 500.ms)
                  .slideY(begin: 0.3, duration: 400.ms)
                  .fadeIn(duration: 400.ms),

              const SizedBox(height: 16),

              // CTA button
              _buildCTAButton()
                  .animate(delay: 650.ms)
                  .slideY(begin: 0.3, duration: 400.ms)
                  .fadeIn(duration: 400.ms),

              const SizedBox(height: 20),

              Center(
                child: Text(
                  'no account needed. just a name.',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ).animate(delay: 800.ms).fadeIn(duration: 500.ms),

              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: TextField(
        controller: _usernameController,
        style: GoogleFonts.nunito(
          color: AppColors.textPrimary,
          fontSize: 16,
        ),
        decoration: InputDecoration(
          hintText: 'your hunter name',
          hintStyle: GoogleFonts.nunito(
            color: AppColors.textMuted,
            fontSize: 16,
          ),
          prefixIcon: const Icon(Icons.person_outline, color: AppColors.textMuted),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        ),
        onSubmitted: (_) => _signIn(),
      ),
    );
  }

  Widget _buildCTAButton() {
    return GestureDetector(
      onTap: _isLoading ? null : _signIn,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.primary,
              AppColors.primary.withOpacity(0.8),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Center(
          child: _isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Text(
                  'START HUNTING',
                  style: GoogleFonts.bebasNeue(
                    fontSize: 22,
                    color: Colors.white,
                    letterSpacing: 3,
                  ),
                ),
        ),
      ),
    );
  }
}
