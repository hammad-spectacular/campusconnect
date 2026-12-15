import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/organizer_provider.dart';
import '../../theme/admin_theme.dart';

/// Opens the create-event dialog. Returns true when the event was saved.
///
/// The dialog is pushed on the root navigator, above the organizer shell, so
/// the provider is handed to it explicitly instead of being looked up from a
/// context that cannot see it.
Future<bool> showOrganizerEventForm(BuildContext context) async {
  final provider = context.read<OrganizerProvider>();
  final created = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => OrganizerEventDialog(
      isSaving: provider.isSaving,
      onSubmit: (draft) => provider.createEvent(
        title: draft.title,
        description: draft.description,
        category: draft.category,
        date: draft.date,
        time: draft.time,
        venue: draft.venue,
        capacity: draft.capacity,
        registrationDeadline: draft.registrationDeadline,
        speaker: draft.speaker,
        posterUrl: draft.posterUrl,
      ),
      onSaved: () => Navigator.of(context).pop(true),
    ),
  );
  return created ?? false;
}

/// The dialog shell: a fixed 560-wide card that fills the screen width on
/// narrow viewports, so the header, body and footer always share one width.
class OrganizerEventDialog extends StatelessWidget {
  const OrganizerEventDialog({
    super.key,
    required this.isSaving,
    required this.onSubmit,
    required this.onSaved,
  });

  final bool isSaving;
  final Future<String?> Function(OrganizerEventDraft draft) onSubmit;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AdminColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SizedBox(
          width: double.infinity,
          child: OrganizerEventForm(
            isSaving: isSaving,
            onSubmit: onSubmit,
            onSaved: onSaved,
          ),
        ),
      ),
    );
  }
}

/// The values a submission carries out of [OrganizerEventForm].
class OrganizerEventDraft {
  const OrganizerEventDraft({
    required this.title,
    required this.description,
    required this.category,
    required this.date,
    required this.time,
    required this.venue,
    required this.capacity,
    required this.registrationDeadline,
    required this.speaker,
    required this.posterUrl,
  });

  final String title;
  final String description;
  final String category;
  final DateTime date;
  final String time;
  final String venue;
  final int capacity;
  final DateTime registrationDeadline;
  final String speaker;
  final String posterUrl;
}

/// Create-event form: a fixed header, a scrolling body and a fixed footer, so
/// the title never floats away from the fields and the actions never wrap.
///
/// It knows nothing about providers: [onSubmit] returns an error message to
/// show, or null when the event was saved.
class OrganizerEventForm extends StatefulWidget {
  const OrganizerEventForm({
    super.key,
    required this.isSaving,
    required this.onSubmit,
    required this.onSaved,
  });

  final bool isSaving;
  final Future<String?> Function(OrganizerEventDraft draft) onSubmit;
  final VoidCallback onSaved;

  @override
  State<OrganizerEventForm> createState() => _OrganizerEventFormState();
}

class _OrganizerEventFormState extends State<OrganizerEventForm> {
  static const _categories = [
    'Seminars',
    'Workshops',
    'Competitions',
    'Sports',
    'Career',
    'Academic',
    'Society',
    'Cultural',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _venueController = TextEditingController();
  final _capacityController = TextEditingController(text: '50');
  final _timeController = TextEditingController(text: '10:00');
  final _speakerController = TextEditingController();
  final _posterController = TextEditingController();

  String _category = _categories.first;
  DateTime _date = DateTime.now().add(const Duration(days: 7));
  DateTime _deadline = DateTime.now().add(const Duration(days: 5));
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _venueController.dispose();
    _capacityController.dispose();
    _timeController.dispose();
    _speakerController.dispose();
    _posterController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool deadline}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: deadline ? _deadline : _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null) return;
    setState(() {
      if (deadline) {
        _deadline = picked;
      } else {
        _date = picked;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _error = null);
    final error = await widget.onSubmit(
      OrganizerEventDraft(
        title: _titleController.text,
        description: _descriptionController.text,
        category: _category,
        date: _date,
        time: _timeController.text,
        venue: _venueController.text,
        capacity: int.tryParse(_capacityController.text.trim()) ?? 0,
        registrationDeadline: _deadline,
        speaker: _speakerController.text,
        posterUrl: _posterController.text,
      ),
    );

    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    widget.onSaved();
  }

  String _formatDate(DateTime value) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${value.day} ${months[value.month - 1]} ${value.year}';
  }

  /// Two fields side by side, stacking only when the dialog is very narrow.
  Widget _pair(Widget first, Widget second) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 420) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 14), second],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: 14),
            Expanded(child: second),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.isSaving;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 12, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'New event',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AdminColors.navy,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Goes to an administrator for approval before '
                      'students can see it.',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: AdminColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: busy ? null : () => Navigator.of(context).pop(false),
                tooltip: 'Close',
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.all(6),
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.close_rounded,
                    size: 19, color: AdminColors.textMuted),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AdminColors.lightGrey),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AdminColors.dangerSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                            fontSize: 12, color: AdminColors.danger),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextFormField(
                    controller: _titleController,
                    textInputAction: TextInputAction.next,
                    decoration:
                        const InputDecoration(labelText: 'Event title'),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                            ? 'Enter an event title'
                            : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _descriptionController,
                    minLines: 3,
                    maxLines: 4,
                    decoration:
                        const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: 14),
                  _pair(
                    DropdownButtonFormField<String>(
                      initialValue: _category,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: _categories
                          .map((value) => DropdownMenuItem(
                                value: value,
                                child: Text(value),
                              ))
                          .toList(),
                      onChanged: (value) => setState(
                          () => _category = value ?? _categories.first),
                    ),
                    TextFormField(
                      controller: _capacityController,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Capacity'),
                      validator: (value) {
                        final parsed = int.tryParse(value?.trim() ?? '');
                        return (parsed == null || parsed <= 0)
                            ? 'Enter a capacity above zero'
                            : null;
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  _pair(
                    _DateField(
                      label: 'Event date',
                      value: _formatDate(_date),
                      onTap: () => _pickDate(deadline: false),
                    ),
                    TextFormField(
                      controller: _timeController,
                      decoration: const InputDecoration(
                          labelText: 'Time', hintText: '18:00'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _pair(
                    _DateField(
                      label: 'Registration deadline',
                      value: _formatDate(_deadline),
                      onTap: () => _pickDate(deadline: true),
                    ),
                    TextFormField(
                      controller: _venueController,
                      decoration: const InputDecoration(labelText: 'Venue'),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                              ? 'Enter a venue'
                              : null,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _pair(
                    TextFormField(
                      controller: _speakerController,
                      decoration: const InputDecoration(
                          labelText: 'Speaker / host (optional)'),
                    ),
                    TextFormField(
                      controller: _posterController,
                      decoration: const InputDecoration(
                          labelText: 'Poster image URL (optional)'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Divider(height: 1, color: AdminColors.lightGrey),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: busy ? null : () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: busy ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AdminColors.blue,
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                ),
                child: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Submit for approval'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 16),
        ),
        child: Text(value, style: const TextStyle(fontSize: 14)),
      ),
    );
  }
}
