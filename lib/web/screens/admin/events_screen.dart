import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/event_model.dart';
import '../../providers/admin_provider.dart';
import '../../theme/admin_theme.dart';
import '../../widgets/admin_dialogs.dart';
import '../../widgets/admin_empty_state.dart';
import '../../widgets/admin_error_banner.dart';
import '../../widgets/admin_panel.dart';
import '../../widgets/admin_poster_thumb.dart';
import '../../widgets/admin_status_badge.dart';
import 'event_details_screen.dart';

/// Lists every event with status filtering. Approvals happen in the detail
/// screen after the administrator has reviewed the full submission.
class AdminEventsScreen extends StatefulWidget {
  const AdminEventsScreen({super.key});

  @override
  State<AdminEventsScreen> createState() => _AdminEventsScreenState();
}

class _AdminEventsScreenState extends State<AdminEventsScreen> {
  String _status = 'pending';
  final _searchController = TextEditingController();

  static const _filters = ['pending', 'approved', 'rejected', 'all'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _moderate(EventModel event, {required bool approve}) async {
    final admin = context.read<AdminProvider>();
    final result = await showAdminConfirmDialog(
      context: context,
      title: approve ? 'Approve event?' : 'Reject event?',
      message: approve
          ? '"${event.title}" will be visible to students and registration '
              'will open according to its schedule.'
          : '"${event.title}" will be marked as rejected. The organizer can '
              'see the reason you provide.',
      confirmLabel: approve ? 'Approve' : 'Reject event',
      destructive: !approve,
      askForReason: !approve,
    );
    if (result?.confirmed != true || !mounted) return;

    final error = approve
        ? await admin.approveEvent(event.eventId)
        : await admin.rejectEvent(event.eventId, result!.reason);
    if (!mounted) return;
    if (error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(approve ? 'Event approved' : 'Event rejected'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminProvider>();
    final stats = admin.stats;
    final all = admin.eventsByStatus(_status);
    final query = _searchController.text.trim().toLowerCase();
    final events = query.isEmpty
        ? all
        : all
            .where((event) =>
                event.title.toLowerCase().contains(query) ||
                event.organizerName.toLowerCase().contains(query) ||
                event.category.toLowerCase().contains(query))
            .toList();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(
              AdminSpacing.lg, AdminSpacing.lg, AdminSpacing.lg, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AdminPageHeader(
                title: 'Event approvals',
                subtitle: 'Review submissions and manage publishing status',
              ),
              const SizedBox(height: 16),
              AdminPanel(
                padding: const EdgeInsets.all(14),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 280,
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search events or organizers',
                          prefixIcon: const Icon(Icons.search,
                              size: 18, color: AdminColors.textMuted),
                          filled: true,
                          fillColor: AdminColors.background,
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AdminRadii.small),
                            borderSide:
                                const BorderSide(color: AdminColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AdminRadii.small),
                            borderSide:
                                const BorderSide(color: AdminColors.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AdminRadii.small),
                            borderSide:
                                const BorderSide(color: AdminColors.blue),
                          ),
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final filter in _filters)
                          ChoiceChip(
                            label: Text(
                              filter[0].toUpperCase() + filter.substring(1),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: _status == filter
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: _status == filter
                                    ? AdminColors.blue
                                    : AdminColors.textSecondary,
                              ),
                            ),
                            showCheckmark: false,
                            selected: _status == filter,
                            selectedColor: AdminColors.blueSoft,
                            backgroundColor: AdminColors.background,
                            side: BorderSide(color: AdminColors.border),
                            onSelected: (_) => setState(() => _status = filter),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AdminSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _StatusCount(
                        label: 'Pending',
                        count: stats.pendingEvents,
                        color: AdminColors.orange,
                        tint: AdminColors.orangeSoft),
                    _StatusCount(
                        label: 'Approved',
                        count: stats.approvedEvents,
                        color: AdminColors.green,
                        tint: AdminColors.greenSoft),
                    _StatusCount(
                        label: 'Rejected',
                        count: stats.rejectedEvents,
                        color: AdminColors.danger,
                        tint: AdminColors.dangerSoft),
                  ],
                ),
                const SizedBox(height: 16),
                if (admin.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: AdminErrorBanner(
                      message: admin.errorMessage!,
                      onDismiss: admin.clearError,
                    ),
                  ),
                Text(
                  '${events.length} event(s)',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AdminColors.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                if (events.isEmpty)
                  AdminPanel(
                    child: AdminEmptyState(
                      icon: Icons.event_available_outlined,
                      title: 'No events found',
                      message: _status == 'pending'
                          ? 'There are no events awaiting approval.'
                          : 'Try a different filter or search term.',
                    ),
                  )
                else
                  AdminPanel(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 6),
                    child: Column(
                      children: [
                        for (final event in events)
                          _EventRow(
                            event: event,
                            onOpen: () {
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => AdminEventDetailsScreen(
                                    eventId: event.eventId),
                              ));
                            },
                            onApprove: () => _moderate(event, approve: true),
                            onReject: () => _moderate(event, approve: false),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusCount extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final Color tint;

  const _StatusCount({
    required this.label,
    required this.count,
    required this.color,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AdminRadii.small),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$count',
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w800, color: color),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
                fontSize: 11.5, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  final EventModel event;
  final VoidCallback onOpen;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _EventRow({
    required this.event,
    required this.onOpen,
    required this.onApprove,
    required this.onReject,
  });

  Color get _accent {
    switch (event.status) {
      case 'approved':
        return AdminColors.green;
      case 'rejected':
        return AdminColors.danger;
      default:
        return AdminColors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AdminColors.lightGrey)),
        ),
        child: Row(
          children: [
            Container(width: 3, height: 44, decoration: BoxDecoration(
              color: _accent,
              borderRadius: BorderRadius.circular(3),
            )),
            const SizedBox(width: 12),
            AdminPosterThumb(url: event.posterUrl),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AdminColors.navy),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    event.description.isEmpty
                        ? event.category
                        : event.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11, color: AdminColors.textMuted),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${event.formattedDate} · ${event.venue} · ${event.organizerName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11, color: AdminColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AdminStatusBadge.event(event.status),
            if (event.status == 'pending') ...[
              const SizedBox(width: 10),
              _RowAction(
                label: 'Reject',
                color: AdminColors.danger,
                filled: false,
                onTap: onReject,
              ),
              const SizedBox(width: 6),
              _RowAction(
                label: 'Approve',
                color: AdminColors.green,
                filled: true,
                onTap: onApprove,
              ),
            ],
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right,
                size: 18, color: AdminColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _RowAction extends StatelessWidget {
  final String label;
  final Color color;
  final bool filled;
  final VoidCallback onTap;

  const _RowAction({
    required this.label,
    required this.color,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? color : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: filled ? Colors.white : color,
            ),
          ),
        ),
      ),
    );
  }
}
