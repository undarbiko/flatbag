import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/components/app_dropdown.dart';
import 'package:flatbag/components/app_scrollbar.dart';
import 'package:flatbag/components/app_search_field.dart';

void main() {
  testWidgets('shows AppScrollbar immediately when list overflows and hides it when items fit', (
    WidgetTester tester,
  ) async {
    int selected = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return Row(
                children: [
                  AppDropdown<int>(
                    key: const Key('overflow_dropdown'),
                    width: 160,
                    maxMenuHeight: 140,
                    value: selected,
                    items: [
                      for (int i = 0; i < 12; i++)
                        AppDropdownOption<int>(
                          itemKey: Key('item_$i'),
                          value: i,
                          label: 'Option $i',
                        ),
                    ],
                    onChanged: (v) => setState(() => selected = v),
                  ),
                  const SizedBox(width: 16),
                  AppDropdown<int>(
                    key: const Key('short_dropdown'),
                    width: 160,
                    maxMenuHeight: 200,
                    value: 0,
                    items: const [
                      AppDropdownOption(value: 0, label: 'Alpha'),
                      AppDropdownOption(value: 1, label: 'Beta'),
                    ],
                    onChanged: (_) {},
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    // Open overflowing dropdown -> AppScrollbar gutter is immediately mounted.
    await tester.tap(find.byKey(const Key('overflow_dropdown')));
    await tester.pumpAndSettle();
    expect(find.byKey(AppDropdown.popupSurfaceKey), findsOneWidget);
    expect(find.byKey(AppScrollbar.gutterKey), findsOneWidget);

    // Clicking the AppScrollbar down arrow scrolls the list without dismissing the popup.
    final listScrollable = tester.state<ScrollableState>(
      find.descendant(of: find.byKey(AppDropdown.popupSurfaceKey), matching: find.byType(Scrollable)),
    );
    expect(listScrollable.position.pixels, equals(0.0));
    await tester.tap(find.byKey(AppScrollbar.downArrowKey));
    await tester.pumpAndSettle();
    expect(find.byKey(AppDropdown.popupSurfaceKey), findsOneWidget);
    expect(listScrollable.position.pixels, greaterThan(0.0));

    // Navigate with ArrowDown + Enter -> selects Option 1 and closes popup.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(selected, equals(1));
    expect(find.byKey(AppDropdown.popupSurfaceKey), findsNothing);

    // Open short dropdown -> fits within maxMenuHeight so no AppScrollbar gutter is shown.
    await tester.tap(find.byKey(const Key('short_dropdown')));
    await tester.pumpAndSettle();
    expect(find.byKey(AppDropdown.popupSurfaceKey), findsOneWidget);
    expect(find.byKey(AppScrollbar.gutterKey), findsNothing);

    // Escape dismisses popup.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(AppDropdown.popupSurfaceKey), findsNothing);
  });

  testWidgets('floating-label toolbar dropdown renders InputDecorator and scrolls long category lists with AppScrollbar', (
    WidgetTester tester,
  ) async {
    String selected = 'All';
    final categories = ['All', for (int i = 1; i <= 20; i++) 'Category $i'];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) {
                return Row(
                  children: [
                    Expanded(
                      child: AppDropdown<String>(
                        key: const Key('category_dropdown'),
                        labelText: 'Category',
                        isExpanded: true,
                        maxMenuHeight: 160,
                        value: selected,
                        items: [
                          for (final c in categories)
                            AppDropdownOption<String>(
                              itemKey: Key('cat_$c'),
                              value: c,
                              label: c,
                            ),
                        ],
                        onChanged: (v) => setState(() => selected = v),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(find.byType(AppLabeledFieldFrame), findsOneWidget);
    expect(find.text('Category'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);

    await tester.tap(find.byKey(const Key('category_dropdown')));
    await tester.pumpAndSettle();
    expect(find.byKey(AppDropdown.popupSurfaceKey), findsOneWidget);
    expect(find.byKey(AppScrollbar.gutterKey), findsOneWidget);

    await tester.tap(find.byKey(const Key('cat_Category 2')));
    await tester.pumpAndSettle();
    expect(selected, 'Category 2');
    expect(find.byKey(AppDropdown.popupSurfaceKey), findsNothing);
    expect(find.text('Category 2'), findsOneWidget);
  });

  testWidgets('pinned header stays open and updates reactively when toggled', (WidgetTester tester) async {
    bool isGlobal = false;
    String selected = 'first';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return AppDropdown<String>(
                key: const Key('header_dropdown'),
                width: 180,
                menuWidth: 240,
                maxMenuHeight: 180,
                value: selected,
                items: const [
                  AppDropdownOption(itemKey: Key('opt_first'), value: 'first', label: 'First'),
                  AppDropdownOption(itemKey: Key('opt_second'), value: 'second', label: 'Second'),
                ],
                pinnedHeaderBuilder: (context) {
                  return GestureDetector(
                    key: const Key('pinned_toggle'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => isGlobal = !isGlobal),
                    child: Text(isGlobal ? 'Global: ON' : 'Global: OFF'),
                  );
                },
                onChanged: (v) => setState(() => selected = v),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('header_dropdown')));
    await tester.pumpAndSettle();
    expect(find.text('Global: OFF'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pinned_toggle')));
    await tester.pumpAndSettle();
    expect(isGlobal, isTrue);
    expect(find.byKey(AppDropdown.popupSurfaceKey), findsOneWidget);
    expect(find.text('Global: ON'), findsOneWidget);

    await tester.tap(find.byKey(const Key('opt_second')));
    await tester.pumpAndSettle();
    expect(selected, equals('second'));
    expect(find.byKey(AppDropdown.popupSurfaceKey), findsNothing);
  });

  testWidgets('scales item and trigger height cleanly at 1.4x text scale without layout errors', (
    WidgetTester tester,
  ) async {
    String selected = 'a';

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.4)),
            child: child!,
          );
        },
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) {
                return AppDropdown<String>(
                  key: const Key('scaled_dropdown'),
                  width: 210,
                  triggerHeight: 34,
                  fontSize: 13.5,
                  maxMenuHeight: 160,
                  value: selected,
                  items: [
                    for (final code in ['a', 'b', 'c', 'd', 'e', 'f', 'g'])
                      AppDropdownOption<String>(
                        itemKey: Key('scaled_$code'),
                        value: code,
                        label: 'Scaled Option $code',
                      ),
                  ],
                  onChanged: (v) => setState(() => selected = v),
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('scaled_dropdown')));
    await tester.pumpAndSettle();
    expect(find.byKey(AppDropdown.popupSurfaceKey), findsOneWidget);
    expect(find.byKey(AppScrollbar.gutterKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
