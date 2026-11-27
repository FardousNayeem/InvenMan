import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:invenman/components/home/github_link.dart';

void main() {
  testWidgets('drawer footer shows the author card as a link', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: NavigationDrawer(
            footer: GithubLink(),
            children: [SizedBox(height: 10)],
          ),
        ),
      ),
    );

    expect(find.text('Fardous Nayeem'), findsOneWidget);
    expect(find.text('View on GitHub'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Fardous Nayeem on GitHub')),
      isSemantics(isLink: true, label: 'Fardous Nayeem on GitHub'),
    );
    expect(GithubLink.url.toString(), 'https://github.com/FardousNayeem');
    handle.dispose();
  });
}
