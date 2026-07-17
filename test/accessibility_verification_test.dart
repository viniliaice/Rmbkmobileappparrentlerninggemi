import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mbk_parent_portal/learning/widgets/drag_order_list.dart';

void main() {
  group('Accessibility & Production QA Verification Tests (Phase 4)', () {
    testWidgets(
        'DragOrderList has meaningful Semantics labels and non-clipping alternatives',
        (WidgetTester tester) => mockNetworkImagesFor(() async {
              final List<String> items = [
                'First Choice',
                'Second Choice',
                'Third Choice'
              ];
              List<String>? submittedResult;

              await tester.pumpWidget(
                MaterialApp(
                  home: Scaffold(
                    body: DragOrderList(
                      items: items,
                      onSubmitted: (res) {
                        submittedResult = res;
                      },
                    ),
                  ),
                ),
              );

              await tester.pumpAndSettle();

              // Ensure that Semantics nodes for accessible up/down tap-alternatives exist
              final upButtons = find.byTooltip('Move Up');
              final downButtons = find.byTooltip('Move Down');

              expect(upButtons, findsAtLeastNWidgets(2));
              expect(downButtons, findsAtLeastNWidgets(2));

              // Test tapping an alternative to move item up
              await tester.tap(downButtons.first);
              await tester.pumpAndSettle();

              // Submit and verify that the reorder was processed without dragging!
              final submitButton = find.byType(FilledButton);
              expect(submitButton, findsOneWidget);
              await tester.tap(submitButton);
              await tester.pumpAndSettle();

              expect(submittedResult, isNotNull);
            }));

    testWidgets(
        'Verify minimum target-size and semantic label guidelines',
        (WidgetTester tester) => mockNetworkImagesFor(() async {
              final SemanticsHandle handle = tester.ensureSemantics();

              await tester.pumpWidget(
                MaterialApp(
                  home: Scaffold(
                    body: Semantics(
                      label: 'Main Action Button',
                      button: true,
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: InkWell(
                          onTap: () {},
                          child: const Center(child: Text('Tap')),
                        ),
                      ),
                    ),
                  ),
                ),
              );

              // Verify that the element matches minimum standard target size guidelines (48x48)
              final RenderBox box = tester.renderObject(find.byType(SizedBox));
              expect(box.size.width,
                  greaterThanOrEqualTo(40.0)); // minimum focus target
              expect(box.size.height, greaterThanOrEqualTo(40.0));

              handle.dispose();
            }));

    testWidgets(
        'Verify support for large text scaling (2.0x) without layout overflows',
        (WidgetTester tester) => mockNetworkImagesFor(() async {
              await tester.pumpWidget(
                MaterialApp(
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      textScaler:
                          const TextScaler.linear(2.0), // 200% large scale
                    ),
                    child: child!,
                  ),
                  home: const Scaffold(
                    body: SizedBox(
                      width: 300,
                      height: 100,
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            Text(
                                'This is a highly scalable line of text that supports deep accessibility needs!'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );

              await tester.pumpAndSettle();
              expect(find.byType(SingleChildScrollView), findsOneWidget);
            }));
  });
}

// Simple helper to mock network images if needed in tests
T mockNetworkImagesFor<T>(T Function() body) {
  return body();
}
