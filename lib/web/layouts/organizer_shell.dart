import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../providers/organizer_provider.dart';
import '../screens/organizer/organizer_event_form.dart';
import '../screens/organizer/organizer_events_screen.dart';
import '../screens/organizer/organizer_overview_screen.dart';
import '../screens/shared/download_app_screen.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_dialogs.dart';

/// Responsive organizer console: fixed sidebar on wide screens, drawer below.
/// Only mounted for signed-in accounts with the organizer role.
class OrganizerShell extends StatefulWidget {
  const OrganizerShell({super.key});

  @override
  State<OrganizerShell> createState() => _OrganizerShellState();
}

class _OrganizerNavItem {
  const _OrganizerNavItem({
    required this.icon,
    required this.label,
    required this.screen,
  });

  final IconData icon;
  final String label;
  final Widget screen;
}

class _OrganizerShellState extends State<OrganizerShell> {
  int _selectedIndex = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  late final List<_OrganizerNavItem> _items = const [
    _OrganizerNavItem(
      icon: Icons.dashboard_outlined,
      label: 'Overview',
      screen: OrganizerOverviewScreen(),
    ),
    _OrganizerNavItem(
      icon: Icons.event_outlined,
      label: 'My Events',
      screen: OrganizerEventsScreen(),
    ),
    _OrganizerNavItem(
      icon: Icons.android,
      label: 'Get the App',
      screen: DownloadAppScreen(),
    ),
  ];

  @override
  void initState() {
    super.initState();
    context.read<OrganizerProvider>().start();
  }

  void _select(int index) {
    setState(() => _selectedIndex = index);
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  Future<void> _createEvent() async {
    final created = await showOrganizerEventForm(context);
    if (!mounted || !created) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Event submitted. An administrator will review it.'),
      ),
    );
  }

  Future<void> _logout() async {
    final result = await showAdminConfirmDialog(
      context: context,
      title: 'Log out?',
      message: 'You will need to sign in again to manage your events.',
      confirmLabel: 'Log out',
      destructive: true,
    );
    if (result?.confirmed != true || !mounted) return;
    await context.read<AuthProvider>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<OrganizerProvider>();
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 960;

    final sidebar = _OrganizerSidebar(
      items: _items,
      selectedIndex: _selectedIndex,
      onSelect: _select,
      onLogout: _logout,
      userName: auth.getUserName(),
      userEmail: auth.user?.email ?? '',
      pendingCount: provider.pendingEvents,
    );

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AdminColors.background,
      drawer: isDesktop ? null : Drawer(child: sidebar),
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isDesktop) SizedBox(width: 248, child: sidebar),
            Expanded(
              child: Column(
                children: [
                  _OrganizerTopBar(
                    title: _items[_selectedIndex].label,
                    userName: auth.getUserName(),
                    onMenu: isDesktop
                        ? null
                        : () => _scaffoldKey.currentState?.openDrawer(),
                    onRefresh: provider.refresh,
                    onCreate: _createEvent,
                    onLogout: _logout,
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

class _OrganizerSidebar extends StatelessWidget {
  final List<_OrganizerNavItem> items;
  final int selectedIndex;
  final void Function(int) onSelect;
  final Future<void> Function() onLogout;
  final String userName;
  final String userEmail;
  final int pendingCount;

  const _OrganizerSidebar({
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
                        'ORGANIZER CONSOLE',
                        style: TextStyle(
                          color: AdminColors.blue,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AdminColors.pinkSoft,
                borderRadius: BorderRadius.circular(AdminRadii.medium),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AdminColors.pink,
                    child: Text(
                      userName.trim().isEmpty
                          ? 'O'
                          : userName.trim()[0].toUpperCase(),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName.isEmpty ? 'Organizer' : userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AdminColors.navy,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Organizer',
                          style: TextStyle(
                              color: AdminColors.pink,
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
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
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
                            if (item.label == 'My Events' && pendingCount > 0)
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

class _OrganizerTopBar extends StatelessWidget {
  final String title;
  final String userName;
  final VoidCallback? onMenu;
  final Future<void> Function() onRefresh;
  final VoidCallback onCreate;
  final Future<void> Function() onLogout;

  const _OrganizerTopBar({
    required this.title,
    required this.userName,
    required this.onMenu,
    required this.onRefresh,
    required this.onCreate,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 640;
    return Container(
      height: 66,
      padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 22),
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
          Flexible(
            child: Text.rich(
              TextSpan(
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AdminColors.textMuted,
                ),
                children: [
                  if (!compact) const TextSpan(text: 'Organizer  /  '),
                  TextSpan(
                    text: title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AdminColors.navy,
                    ),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (compact)
            IconButton(
              onPressed: onCreate,
              tooltip: 'New event',
              icon: const Icon(Icons.add_circle_outline_rounded,
                  size: 22, color: AdminColors.blue),
            )
          else
            FilledButton.icon(
              onPressed: onCreate,
              style: FilledButton.styleFrom(
                backgroundColor: AdminColors.blue,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('New event',
                  style: TextStyle(fontSize: 12.5)),
            ),
          IconButton(
            onPressed: () async => onRefresh(),
            tooltip: 'Refresh data',
            icon: const Icon(Icons.refresh_rounded,
                size: 20, color: AdminColors.textSecondary),
          ),
          Container(
            padding: EdgeInsets.symmetric(
                horizontal: compact ? 6 : 10, vertical: 6),
            decoration: BoxDecoration(
              color: AdminColors.pinkSoft,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: AdminColors.pink,
                  child: Text(
                    userName.trim().isEmpty
                        ? 'O'
                        : userName.trim()[0].toUpperCase(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Text(
                      userName.isEmpty ? 'Organizer' : userName,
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
              ],
            ),
          ),
          IconButton(
            onPressed: () async => onLogout(),
            tooltip: 'Log out',
            icon: const Icon(Icons.logout_rounded,
                size: 19, color: AdminColors.pink),
          ),
        ],
      ),
    );
  }
}
