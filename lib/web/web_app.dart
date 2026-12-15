import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'layouts/admin_shell.dart';
import 'layouts/organizer_shell.dart';
import 'providers/admin_provider.dart';
import 'providers/organizer_provider.dart';
import 'screens/admin/login_screen.dart';
import 'screens/shared/download_app_screen.dart';
import 'theme/admin_theme.dart';

/// Web-only root. Mobile keeps using SplashScreen in main.dart.
class WebApp extends StatefulWidget {
  const WebApp({super.key});

  @override
  State<WebApp> createState() => _WebAppState();
}

class _WebAppState extends State<WebApp> {
  bool _initializing = true;

  @override
  void initState() {
    super.initState();
    context.read<AuthProvider>().initialize().whenComplete(() {
      if (mounted) setState(() => _initializing = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        if (_initializing || (auth.isLoading && auth.user == null)) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 14),
                  Text(
                    'Checking session…',
                    style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
            ),
          );
        }

        if (!auth.isLoggedIn) return const AdminLoginScreen();

        if (auth.userRole == 'organizer') {
          return ChangeNotifierProvider<OrganizerProvider>(
            create: (_) => OrganizerProvider(authProvider: auth),
            child: const OrganizerShell(),
          );
        }

        if (auth.userRole != 'admin') {
          return _WebAccessDenied(
            name: auth.getUserName(),
            email: auth.user?.email ?? '',
            role: auth.userRole,
            onLogout: auth.logout,
          );
        }

        return ChangeNotifierProvider<AdminProvider>(
          create: (_) => AdminProvider(authProvider: auth),
          child: const AdminShell(),
        );
      },
    );
  }
}

class _WebAccessDenied extends StatelessWidget {
  final String name;
  final String email;
  final String role;
  final Future<void> Function() onLogout;

  const _WebAccessDenied({
    required this.name,
    required this.email,
    required this.role,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminColors.background,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Card(
            margin: const EdgeInsets.all(24),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFEF3C7),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.lock_outline,
                        size: 28, color: Color(0xFFB45309)),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Console access required',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.navy),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Signed in as $name ($email). This web console is for '
                    'administrators and organizers. This account has the '
                    '"${role.isEmpty ? 'student' : role}" role, which uses the '
                    'CampusConnect mobile app.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const DownloadAppScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.android, size: 18),
                      label: const Text('Get the mobile app'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: onLogout,
                      icon: const Icon(Icons.logout_rounded, size: 17),
                      label: const Text('Sign out'),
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
