import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../theme/admin_theme.dart';
import '../shared/download_app_screen.dart';

/// Sign-in screen used only on web. Uses the existing AuthProvider / AuthService.
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _localError;
  bool _isResetting = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    setState(() => _localError = null);

    final success = await auth.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    if (!success) {
      setState(() =>
          _localError = auth.errorMessage ?? 'Unable to sign in. Try again.');
    } else if (auth.userRole != 'admin' && auth.userRole != 'organizer') {
      setState(() => _localError =
          'This account does not have admin or organizer access. '
          'Student accounts use the CampusConnect mobile app.');
      await auth.logout();
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _localError =
          'Enter your email address above, then choose "Forgot password?".');
      return;
    }

    final auth = context.read<AuthProvider>();
    setState(() {
      _isResetting = true;
      _localError = null;
    });
    final success = await auth.resetPassword(email);
    if (!mounted) return;
    setState(() => _isResetting = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset link sent to $email')),
      );
    } else {
      setState(() => _localError =
          auth.errorMessage ?? 'Could not send a reset link. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: AdminColors.background,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Container(
            margin: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Flex(
                direction: isWide ? Axis.horizontal : Axis.vertical,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    constraints: isWide
                        ? const BoxConstraints(
                            minWidth: 340, maxWidth: 340, minHeight: 520)
                        : const BoxConstraints(minHeight: 150),
                    padding: const EdgeInsets.all(32),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AdminColors.navy, AdminColors.blue],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: AdminColors.blue,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.school_rounded,
                              color: Colors.white, size: 24),
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'CampusConnect',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Admin & Organizer Console',
                          style: TextStyle(
                              color: Color(0xFF93C5FD),
                              fontSize: 14,
                              fontWeight: FontWeight.w600),
                        ),
                        if (isWide) ...[
                          const SizedBox(height: 28),
                          const _BrandPoint(
                              icon: Icons.approval_outlined,
                              text: 'Review and approve events'),
                          const SizedBox(height: 14),
                          const _BrandPoint(
                              icon: Icons.people_outline,
                              text: 'Manage users and roles'),
                          const SizedBox(height: 14),
                          const _BrandPoint(
                              icon: Icons.campaign_outlined,
                              text: 'Publish campus announcements'),
                        ],
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(32),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Sign in',
                              style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AdminColors.navy),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Use your admin or organizer account for this '
                              'Firebase project.',
                              style: TextStyle(
                                  fontSize: 12.5,
                                  color: AdminColors.textMuted),
                            ),
                            const SizedBox(height: 24),
                            if (_localError != null)
                              Container(
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: const Color(0xFFFECACA)),
                                ),
                                child: Text(
                                  _localError!,
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF991B1B)),
                                ),
                              ),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email / admin ID',
                                hintText: 'admin@yourcampus.edu',
                                prefixIcon:
                                    Icon(Icons.email_outlined, size: 18),
                              ),
                              validator: (value) {
                                final email = value?.trim() ?? '';
                                if (email.isEmpty) {
                                  return 'Enter your email address';
                                }
                                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                    .hasMatch(email)) {
                                  return 'Enter a valid email address';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon:
                                    const Icon(Icons.lock_outline, size: 18),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                      () => _obscurePassword =
                                          !_obscurePassword),
                                  icon: Icon(_obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                      size: 18),
                                ),
                              ),
                              validator: (value) => (value == null ||
                                      value.isEmpty)
                                  ? 'Password is required'
                                  : null,
                              onFieldSubmitted: (_) => _login(),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _isResetting ? null : _resetPassword,
                                child: Text(_isResetting
                                    ? 'Sending reset link…'
                                    : 'Forgot password?'),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 46,
                              child: ElevatedButton(
                                onPressed: auth.isLoading ? null : _login,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AdminColors.blue,
                                ),
                                child: auth.isLoading
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white),
                                      )
                                    : const Text('Sign in'),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Center(
                              child: TextButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const DownloadAppScreen(),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.android,
                                    size: 17,
                                    color: AdminColors.blue),
                                label: const Text(
                                  'Get the CampusConnect app',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AdminColors.blue,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            const _SignInHelp(),
                          ],
                        ),
                      ),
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
}

class _BrandPoint extends StatelessWidget {
  final IconData icon;
  final String text;

  const _BrandPoint({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: const Color(0xFF60A5FA)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
                color: Color(0xFFCBD5E1), fontSize: 12.5),
          ),
        ),
      ],
    );
  }
}

/// Bottom help block. It intentionally never shows or stores a password.
class _SignInHelp extends StatelessWidget {
  const _SignInHelp();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.info_outline,
                  size: 16, color: AdminColors.blue),
              const SizedBox(width: 8),
              Text(
                'Console sign-in details',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AdminColors.navy,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const _HelpRow(
            label: 'Email / ID',
            value: 'The email of a Firebase Auth user with role "admin" or '
                '"organizer".',
          ),
          const SizedBox(height: 7),
          const _HelpRow(
            label: 'Password',
            value: 'The password for that account. Use "Forgot password?" '
                'above to reset it via email.',
          ),
          const SizedBox(height: 10),
          const Text(
            'Credentials are managed in Firebase Authentication and are never '
            'displayed or stored by this dashboard.',
            style: TextStyle(
                fontSize: 11, color: AdminColors.textMuted, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _HelpRow extends StatelessWidget {
  final String label;
  final String value;

  const _HelpRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AdminColors.textSecondary),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
                fontSize: 11.5,
                color: AdminColors.textSecondary,
                height: 1.45),
          ),
        ),
      ],
    );
  }
}
