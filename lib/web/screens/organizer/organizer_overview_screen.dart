import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/auth_provider.dart';
import '../../providers/organizer_provider.dart';
import '../../screens/organizer/organizer_event_form.dart';
import '../../theme/admin_theme.dart';
import '../../widgets/organizer_event_tile.dart';

/// Organizer landing page: counts, approval state and recent activity.
class OrganizerOverviewScreen extends StatelessWidget {
  const OrganizerOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrganizerProvider>();
    final auth = context.watch<AuthProvider>();
    final recent = provider.events.take(5).toList();

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const AdminPageHeader(
          title: 'Overview',
          subtitle: 'Your events, registrations and approval status',
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _StatCard(
              label: 'Total events',
              value: '${provider.totalEvents}',
              icon: Icons.event_outlined,
              color: AdminColors.blue,
              tint: AdminColors.blueSoft,
            ),
            _StatCard(
              label: 'Awaiting approval',
              value: '${provider.pendingEvents}',
              icon: Icons.hourglass_top_rounded,
              color: AdminColors.orange,
              tint: AdminColors.orangeSoft,
            ),
            _StatCard(
              label: 'Live events',
              value: '${provider.approvedEvents}',
              icon: Icons.verified_outlined,
              color: AdminColors.green,
              tint: AdminColors.greenSoft,
            ),
            _StatCard(
              label: 'Registrations',
              value: '${provider.totalRegistrations}',
              icon: Icons.groups_outlined,
              color: AdminColors.purple,
              tint: AdminColors.purpleSoft,
            ),
          ],
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AdminColors.navy, AdminColors.blue],
            ),
            borderRadius: BorderRadius.circular(AdminRadii.large),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 460;
              final icon = const Icon(Icons.campaign_outlined,
                  color: Colors.white, size: 30);
              final text = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome${auth.getUserName().isEmpty ? '' : ', ${auth.getUserName()}'}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Create an event and it goes to the administrator for '
                    'approval before students can see it.',
                    style: TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],
              );
              final button = FilledButton.icon(
                onPressed: () async {
                  final created = await showOrganizerEventForm(context);
                  if (created && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Event submitted. An administrator will review it.'),
                      ),
                    );
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AdminColors.navy,
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('New event'),
              );
              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        icon,
                        const SizedBox(width: 14),
                        Expanded(child: text),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(width: double.infinity, child: button),
                  ],
                );
              }
              return Row(
                children: [
                  icon,
                  const SizedBox(width: 16),
                  Expanded(child: text),
                  const SizedBox(width: 12),
                  button,
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Recent events',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AdminColors.navy,
                ),
              ),
            ),
            if (provider.rejectedEvents > 0)
              Text(
                '${provider.rejectedEvents} rejected',
                style: const TextStyle(
                    fontSize: 11.5, color: AdminColors.danger),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (provider.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (provider.errorMessage != null)
          _Notice(
            message: provider.errorMessage!,
            color: AdminColors.danger,
            background: AdminColors.dangerSoft,
          )
        else if (recent.isEmpty)
          const _EmptyEvents()
        else
          for (final event in recent) ...[
            OrganizerEventTile(event: event),
            const SizedBox(height: 10),
          ],
        if (provider.events.length > recent.length)
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Showing ${recent.length} of ${provider.events.length} events — '
              'open "My Events" for the full list.',
              style: const TextStyle(
                  fontSize: 11.5, color: AdminColors.textMuted),
            ),
          ),
        const SizedBox(height: 24),
        if (provider.totalEvents == 0 && !provider.isLoading) ...[
          const _Notice(
            message: 'Until your first event is approved, students see nothing '
                'from your account — approvals are handled by an administrator.',
            color: AdminColors.blue,
            background: AdminColors.blueSoft,
          ),
        ],
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color tint;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 214,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.surface,
        borderRadius: BorderRadius.circular(AdminRadii.medium),
        border: Border.all(color: AdminColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(AdminRadii.small),
            ),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AdminColors.navy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 2,
                  style: const TextStyle(
                      fontSize: 10.5, color: AdminColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final String message;
  final Color color;
  final Color background;

  const _Notice({
    required this.message,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AdminRadii.small),
      ),
      child: Text(
        message,
        style: TextStyle(fontSize: 12, color: color, height: 1.5),
      ),
    );
  }
}

class _EmptyEvents extends StatelessWidget {
  const _EmptyEvents();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 20),
      decoration: BoxDecoration(
        color: AdminColors.surface,
        borderRadius: BorderRadius.circular(AdminRadii.medium),
        border: Border.all(color: AdminColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.event_note_outlined,
              size: 30, color: AdminColors.textMuted),
          SizedBox(height: 10),
          Text(
            'No events yet',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AdminColors.navy,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Create your first event to get started.',
            style: TextStyle(fontSize: 12, color: AdminColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
