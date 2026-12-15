import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../providers/admin_provider.dart';
import '../screens/admin/analytics_screen.dart';
import '../screens/admin/announcements_screen.dart';
import '../screens/admin/dashboard_screen.dart';
import '../screens/admin/events_screen.dart';
import '../screens/admin/users_screen.dart';
import '../screens/shared/download_app_screen.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_dialogs.dart';

/// Responsive shared layout: fixed sidebar on wide screens, drawer on narrow.
/// Navigation is role-based and only mounted for signed-in admins.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminNavItem {
  const _AdminNavItem({
    required this.icon,
    required this.label,
    required this.screen,
  });

  final IconData icon;
  final String label;
  final Widget screen;
}

class _AdminShellState extends State<AdminShell> {
  int _selectedIndex = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  late final List<_AdminNavItem> _items;

  @override
  void initState() {
    super.initState();
    _items = const [
      _AdminNavItem(
        icon: Icons.dashboard_outlined,
        label: 'Dashboard',
        screen: AdminDashboardScreen(),
      ),
      _AdminNavItem(
        icon: Icons.event_outlined,
        label: 'Event Approvals',
        screen: AdminEventsScreen(),
      ),
      _AdminNavItem(
        icon: Icons.people_outline,
        label: 'User Management',
        screen: AdminUsersScreen(),
      ),
      _AdminNavItem(
        icon: Icons.campaign_outlined,
        label: 'Announcements',
        screen: AdminAnnouncementsScreen(),
      ),
      _AdminNavItem(
        icon: Icons.analytics_outlined,
        label: 'Analytics',
        screen: AdminAnalyticsScreen(),
      ),
      _AdminNavItem(
        icon: Icons.android,
        label: 'Get the App',
        screen: DownloadAppScreen(),
      ),
    ];

    // All dashboard data comes from live Firestore streams.
    context.read<AdminProvider>().start();
  }

  void _select(int index) {
    setState(() => _selectedIndex = index);
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  /// Real logout: confirmation → Firebase Auth sign-out via the existing
  /// AuthProvider → state cleared → WebApp guard returns to the login screen.
  Future<void> _logout() async {
    final result = await showAdminConfirmDialog(
      context: context,
      title: 'Log out?',
      message: 'You will need to sign in again to access the admin dashboard.',
      confirmLabel: 'Log out',
      destructive: true,
    );
    if (result?.confirmed != true || !mounted) return;
    await context.read<AuthProvider>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final admin = context.watch<AdminProvider>();
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 960;

    final sidebar = _AdminSidebar(
      items: _items,
      selectedIndex: _selectedIndex,
      onSelect: _select,
      onLogout: _logout,
      userName: auth.getUserName(),
      userEmail: auth.user?.email ?? '',
      pendingCount: admin.stats.pendingEvents,
    );

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AdminColors.background,
      drawer: isDesktop ? null : Drawer(child: sidebar),
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isDesktop)
              SizedBox(width: 248, child: sidebar),
            Expanded(
              child: Column(
                children: [
                  _AdminTopBar(
                    title: _items[_selectedIndex].label,
                    userName: auth.getUserName(),
                    pendingCount: admin.stats.pendingEvents,
                    onMenu: isDesktop
                        ? null
                        : () => _scaffoldKey.currentState?.openDrawer(),
                    onRefresh: admin.refresh,
                    onOpenApprovals: () => _select(1),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: KeyedSubtree(
                        key: ValueKey<int>(_selectedIndex),
                        child: _items[_selectedIndex].screen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminSidebar extends StatelessWidget {
  final List<_AdminNavItem> items;
  final int selectedIndex;
  final void Function(int) onSelect;
  final Future<void> Function() onLogout;
  final String userName;
  final String userEmail;
  final int pendingCount;

  const _AdminSidebar({
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    required this.onLogout,
    required this.userName,
    required this.userEmail,
    required this.pendingCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AdminColors.surface,
        border: Border(right: BorderSide(color: AdminColors.sidebarBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AdminColors.blue,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(Icons.school_rounded,
                      color: Colors.white, size: 21),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CampusConnect',
                        style: TextStyle(
                          color: AdminColors.navy,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'ADMIN CONSOLE',
                        style: TextStyle(
                          color: AdminColors.blue,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Admin profile section.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AdminColors.blueSoft,
                borderRadius: BorderRadius.circular(AdminRadii.medium),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AdminColors.blue,
                    child: Text(
                      userName.trim().isEmpty ? 'A' : userName.trim()[0].toUpperCase(),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName.isEmpty ? 'Administrator' : userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AdminColors.navy,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Administrator',
                          style: const TextStyle(
                              color: AdminColors.blue,
                              fontSize: 10,
                              fontWeight: FontWeight.w600),
                        ),
                        if (userEmail.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            userEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AdminColors.textMuted, fontSize: 9.5),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'MENU',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: AdminColors.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final selected = index == selectedIndex;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AdminRadii.small),
                      hoverColor: AdminColors.sidebarHover,
                      onTap: () => onSelect(index),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        decoration: BoxDecoration(
                          color: selected
                              ? AdminColors.blueSoft
                              : Colors.transparent,
                          borderRadius:
                              BorderRadius.circular(AdminRadii.small),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              item.icon,
                              size: 19,
                              color: selected
                                  ? AdminColors.blue
                                  : AdminColors.textSecondary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? AdminColors.blue
                                      : AdminColors.textSecondary,
                                ),
                              ),
                            ),
                            if (item.label == 'Event Approvals' &&
                                pendingCount > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AdminColors.orange,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '$pendingCount',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const Divider(height: 1, color: AdminColors.lightGrey),

          // Clearly visible, labelled logout option.
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(AdminRadii.small),
                onTap: onLogout,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: AdminColors.pinkSoft,
                    borderRadius: BorderRadius.circular(AdminRadii.small),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.logout_rounded,
                          size: 19, color: AdminColors.pink),
                      SizedBox(width: 12),
                      Text(
                        'Logout',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AdminColors.pink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminTopBar extends StatelessWidget {
  final String title;
  final String userName;
  final int pendingCount;
  final VoidCallback? onMenu;
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenApprovals;

  const _AdminTopBar({
    required this.title,
    required this.userName,
    required this.pendingCount,
    required this.onMenu,
    required this.onRefresh,
    required this.onOpenApprovals,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: const BoxDecoration(
        color: AdminColors.surface,
        border: Border(bottom: BorderSide(color: AdminColors.border)),
      ),
      child: Row(
        children: [
          if (onMenu != null)
            IconButton(
              onPressed: onMenu,
              icon: const Icon(Icons.menu_rounded, color: AdminColors.navy),
            ),
          RichText(
            text: TextSpan(
              style: const TextStyle(
                fontSize: 13.5,
                color: AdminColors.textMuted,
              ),
              children: [
                const TextSpan(text: 'Admin'),
                const TextSpan(text: '  /  '),
                TextSpan(
                  text: title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AdminColors.navy,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),

          // Functional notification: jumps to pending approvals.
          Stack(
            children: [
              IconButton(
                onPressed: onOpenApprovals,
                tooltip: 'Pending approvals',
                icon: const Icon(Icons.notifications_none_rounded,
                    size: 21, color: AdminColors.textSecondary),
              ),
              if (pendingCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AdminColors.orange,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                        minWidth: 16, minHeight: 16),
                    child: Text(
                      '$pendingCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            onPressed: onRefresh,
            tooltip: 'Refresh data',
            icon: const Icon(Icons.refresh_rounded,
                size: 20, color: AdminColors.textSecondary),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AdminColors.blueSoft,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: AdminColors.blue,
                  child: Text(
                    userName.trim().isEmpty
                        ? 'A'
                        : userName.trim()[0].toUpperCase(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    userName.isEmpty ? 'Admin' : userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AdminColors.navy,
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
}
