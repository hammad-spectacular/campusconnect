import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_connect/theme/app_theme.dart';
import 'package:campus_connect/web/screens/organizer/organizer_event_form.dart';
import 'package:campus_connect/web/theme/admin_theme.dart';

/// The broken dialog put the title above a band of empty space and wrapped the
/// primary action onto its own full-width row. These checks pin the corrected
/// geometry: a compact header, and one right-aligned action row.
void main() {
  Widget harness({required Size surface}) => MediaQuery(
        data: MediaQueryData(size: surface),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            backgroundColor: AdminColors.background,
            body: OrganizerEventDialog(
              isSaving: false,
              onSubmit: (_) async => null,
              onSaved: () {},
            ),
          ),
        ),
      );

  Future<void> pumpAt(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness(surface: size));
    await tester.pumpAndSettle();
  }

  testWidgets('header sits tight under the title and above the fields',
      (tester) async {
    // The viewport from the reported screenshot (846x834 device px at 1.5x).
    await pumpAt(tester, const Size(564, 556));

    expect(tester.takeException(), isNull);

    final dialogRect = tester.getRect(find.byType(Dialog));
    final titleRect = tester.getRect(find.text('New event'));
    final fieldsRect = tester.getRect(find.text('Event title'));
    final headerDividers = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(Divider),
    );

    expect(dialogRect.width, lessThanOrEqualTo(560));
    expect(dialogRect.width, lessThanOrEqualTo(564 - 48));

    // The title is the first thing in the dialog, in the header band.
    expect(titleRect.top - dialogRect.top, lessThan(30));

    // No dead band: the fields start soon after the header divider, and the
    // header divider is close under the title.
    final firstDivider = tester.getRect(headerDividers.first);
    expect(firstDivider.top - titleRect.bottom, lessThan(48));
    expect(fieldsRect.top - firstDivider.bottom, lessThan(40));
    expect(fieldsRect.top - dialogRect.top, lessThan(140));
  });

  testWidgets('Cancel and Submit share one right-aligned row',
      (tester) async {
    await pumpAt(tester, const Size(564, 556));

    final cancelRect = tester.getRect(find.widgetWithText(TextButton, 'Cancel'));
    final submitRect = tester
        .getRect(find.widgetWithText(FilledButton, 'Submit for approval'));
    final dialogRect = tester.getRect(find.byType(Dialog));

    // One row, not two: both actions are vertically centred on each other.
    expect((cancelRect.center.dy - submitRect.center.dy).abs(), lessThan(1.5));

    // The primary action no longer stretches across the dialog.
    expect(submitRect.width, lessThan(240));
    expect(submitRect.width, lessThan(dialogRect.width * 0.6));

    // Both sit inside the footer, close to the bottom edge.
    expect(dialogRect.bottom - submitRect.bottom, lessThan(30));
    expect(cancelRect.right, lessThanOrEqualTo(submitRect.left));
    expect(submitRect.right, lessThanOrEqualTo(dialogRect.right - 20));
  });

  testWidgets('form body scrolls instead of pushing the footer off screen',
      (tester) async {
    await pumpAt(tester, const Size(564, 556));

    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(tester.takeException(), isNull);

    final dialogRect = tester.getRect(find.byType(Dialog));
    expect(dialogRect.bottom, lessThanOrEqualTo(556));
  });

  testWidgets('two columns stay side by side on a laptop viewport',
      (tester) async {
    await pumpAt(tester, const Size(1280, 800));

    final category = tester.getRect(find.text('Category'));
    final capacity = tester.getRect(find.text('Capacity'));
    expect((category.center.dy - capacity.center.dy).abs(), lessThan(2));
    expect(category.left, lessThan(capacity.left));
  });

  testWidgets('narrow viewport stacks the paired fields', (tester) async {
    await pumpAt(tester, const Size(400, 720));

    final category = tester.getRect(find.text('Category'));
    final capacity = tester.getRect(find.text('Capacity'));
    expect(capacity.top, greaterThan(category.bottom));
    expect(tester.takeException(), isNull);
  });
}
