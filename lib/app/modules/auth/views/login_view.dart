import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/values/app_constants.dart';
import '../../../data/services/repositories.dart';
import '../../../routes/app_routes.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailC = TextEditingController();
  final _passwordC = TextEditingController();
  bool _obscurePassword = true;
  bool _hasCredentials = false;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAccessState();
  }

  @override
  void dispose() {
    _emailC.dispose();
    _passwordC.dispose();
    super.dispose();
  }

  Future<void> _loadAccessState() async {
    final hasCredentials = await AuthService.instance.hasCredentials();
    final savedEmail = await AuthService.instance.savedEmail();
    if (!mounted) return;
    setState(() {
      _hasCredentials = hasCredentials;
      _emailC.text = savedEmail ?? '';
      _isLoading = false;
    });
  }

  Future<void> _signIn() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final result = await AuthService.instance.signIn(
      _emailC.text.trim(),
      _passwordC.text,
    );
    if (!mounted) return;
    if (result.isInvalid) {
      final msg = result.message ??
          (result.failureReason == AuthFailureReason.locked
              ? 'Too many failed attempts. Try again later.'
              : 'Incorrect email or password.');
      setState(() {
        _error = msg;
        _isLoading = false;
      });
      return;
    }
    if (result.message != null && result.message!.isNotEmpty) {
      Get.snackbar('Signed in', result.message!,
          snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16));
    }
    Get.offAllNamed(Routes.shell);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        if (!wide) return _mobileLayout();
        return Row(
          children: [
            SizedBox(width: constraints.maxWidth * 0.46, child: _brandPanel()),
            Expanded(child: _formPanel()),
          ],
        );
      }),
    );
  }

  Widget _brandPanel() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.sidebarBg,
        gradient: AppColors.sidebarGradient,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(48, 44, 48, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: const Icon(Icons.track_changes_rounded, color: AppColors.primary, size: 19),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    AppConstants.appName,
                    style: TextStyle(
                      fontFamily: AppTheme.serifFamily,
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: AppColors.sidebarText,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              const Text(
                'WORKFORCE, REFINED',
                style: TextStyle(
                  color: AppColors.sidebarMuted,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2.2,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Attendance with\nclarity and precision.',
                style: TextStyle(
                  fontFamily: AppTheme.serifFamily,
                  fontSize: 38,
                  height: 1.12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.sidebarText,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 24),
              const SizedBox(
                width: 340,
                child: Text(
                  'A calm, considered workspace for managing employees, attendance, overtime, payroll, and leave.',
                  style: TextStyle(
                    color: AppColors.sidebarMuted,
                    fontSize: 13,
                    height: 1.6,
                  ),
                ),
              ),
              const Spacer(),
              const Divider(color: Colors.white24, height: 1),
              const SizedBox(height: 20),
              const Text(
                'ENDUR  /  UAE',
                style: TextStyle(
                  color: AppColors.sidebarMuted,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formPanel() {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _hasCredentials ? 'SIGN IN' : 'CREATE ACCESS',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _hasCredentials ? 'Welcome back' : 'Set your access',
                    style: const TextStyle(
                      fontFamily: AppTheme.serifFamily,
                      fontSize: 34,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _hasCredentials
                        ? 'Use the email and password saved on this device.'
                        : 'Choose the email and password you will use to sign in. These credentials are saved on this device.',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 34),
                  TextFormField(
                    controller: _emailC,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      final value = v?.trim() ?? '';
                      if (value.isEmpty) return 'Email is required';
                      if (!value.contains('@')) return 'Enter a valid email';
                      return null;
                    },
                    decoration: const InputDecoration(
                      labelText: 'Email address',
                      prefixIcon: Icon(Icons.mail_outline, size: 19),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordC,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _signIn(),
                    validator: (v) => (v == null || v.isEmpty) ? 'Password is required' : null,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline, size: 19),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          size: 18,
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: AppColors.danger, fontSize: 12.5),
                      ),
                    ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _signIn,
                      child: _isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_hasCredentials ? 'Sign In' : 'Create Access'),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text(
                          "Don't have an account? ",
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                        ),
                        GestureDetector(
                          onTap: () => Get.toNamed(Routes.signup),
                          child: const Text(
                            'Sign up',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Center(
                    child: Text(
                      '© 2026 WorkTrack  •  Private workforce system',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 10.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _mobileLayout() {
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 34),
              decoration: const BoxDecoration(
                color: AppColors.sidebarBg,
                gradient: AppColors.sidebarGradient,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: const Icon(Icons.track_changes_rounded, color: AppColors.primary, size: 17),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        AppConstants.appName,
                        style: TextStyle(
                          fontFamily: AppTheme.serifFamily,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.sidebarText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'Attendance with\nclarity and precision.',
                    style: TextStyle(
                      fontFamily: AppTheme.serifFamily,
                      fontSize: 27,
                      height: 1.15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.sidebarText,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: _formPanel(),
            ),
          ],
        ),
      ),
    );
  }
}
