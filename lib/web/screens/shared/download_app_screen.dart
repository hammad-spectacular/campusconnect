import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme/admin_theme.dart';
import '../../widgets/admin_panel.dart';

/// Shared "Get the app" page shown in both the admin and organizer consoles.
/// Offers a direct download of the Android APK bundled with the web build.
class DownloadAppScreen extends StatelessWidget {
  const DownloadAppScreen({super.key});

  static const String _apkPath = 'downloads/app-release.apk';
  static const String _apkFileName = 'CampusConnect.apk';

  Future<void> _download(BuildContext context) async {
    final uri = Uri.base.resolve(_apkPath);
    final launched = await launchUrl(
      uri,
      webOnlyWindowName: '_self',
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not start the download.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 720;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AdminSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AdminPageHeader(
                title: 'CampusConnect Mobile App',
                subtitle:
                    'Install the Android app to browse events, register, '
                    'and collect your QR ticket on your phone.',
              ),
              const SizedBox(height: AdminSpacing.lg),
              AdminPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AdminColors.blue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.android,
                            size: 30,
                            color: AdminColors.blue,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Android APK',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AdminColors.navy,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                'Version 1.0.0 · ~69 MB',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AdminColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'This file is the installable Android build of '
                      'CampusConnect. Download it, open it on an Android '
                      'device, and allow installation from unknown sources '
                      'when prompted.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.55,
                        color: AdminColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        onPressed: () => _download(context),
                        icon: const Icon(Icons.download_rounded, size: 20),
                        label: Text(
                          isWide
                              ? 'Download $_apkFileName'
                              : 'Download app',
                          style: const TextStyle(fontSize: 14),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AdminColors.blue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
