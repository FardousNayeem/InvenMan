import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/components/common/dialogs/app_form_dialog.dart';

void main() {
  Future<void> open(WidgetTester tester, Widget dialog) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showDialog<bool>(context: context, builder: (_) => dialog),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('Enter in a field submits through AppFormDialog.submit', (
    tester,
  ) async {
    var submitted = 0;
    await open(
      tester,
      AppFormDialog(
        title: 'T',
        primaryLabel: 'Save',
        onSubmit: () async {
          submitted++;
          return true;
        },
        child: Builder(
          builder: (c) =>
              TextField(onSubmitted: (_) => AppFormDialog.submit(c)),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'x');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(submitted, 1);
    expect(find.byType(AppFormDialog), findsNothing);
  });

  testWidgets('errors stay inline and the dialog stays open', (tester) async {
    await open(
      tester,
      AppFormDialog(
        title: 'T',
        primaryLabel: 'Save',
        onSubmit: () async => throw const AppException.validation(
          code: 'x',
          message: 'Enter a whole number.',
        ),
        child: const SizedBox(),
      ),
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a whole number.'), findsOneWidget);
    expect(find.byType(AppFormDialog), findsOneWidget);
  });

  testWidgets('primaryEnabled false blocks the button and Enter', (
    tester,
  ) async {
    var submitted = 0;
    await open(
      tester,
      AppFormDialog(
        title: 'T',
        primaryLabel: 'Delete',
        primaryEnabled: false,
        onSubmit: () async {
          submitted++;
          return true;
        },
        child: Builder(
          builder: (c) =>
              TextField(onSubmitted: (_) => AppFormDialog.submit(c)),
        ),
      ),
    );
    await tester.tap(find.text('Delete'));
    await tester.enterText(find.byType(TextField), 'x');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(submitted, 0);
  });
}
