import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miniplayer/miniplayer.dart';

const _minHeight = 70.0;
const _maxHeight = 500.0;

Future<MiniplayerController> _pumpMiniplayer(
  WidgetTester tester, {
  VoidCallback? Function(MiniplayerController)? onTapWhenMinimized,
  VoidCallback? Function(MiniplayerController)? onTapWhenExpanded,
  ValueChanged<double>? onHeightChanged,
}) async {
  final controller = MiniplayerController();
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Miniplayer(
          minHeight: _minHeight,
          maxHeight: _maxHeight,
          controller: controller,
          onTapWhenMinimized: onTapWhenMinimized?.call(controller),
          onTapWhenExpanded: onTapWhenExpanded?.call(controller),
          onHeightChanged: onHeightChanged,
          builder: (height, percentage) => const SizedBox.expand(),
        ),
      ),
    ),
  );
  return controller;
}

double _panelHeight(WidgetTester tester) =>
    tester.getSize(find.byType(Material).last).height;

Future<void> _tapPanel(WidgetTester tester) async {
  // the bottom of the screen is always inside the panel
  final screen = tester.getSize(find.byType(Scaffold));
  await tester.tapAt(Offset(screen.width / 2, screen.height - 10));
  await tester.pumpAndSettle();
}

VoidCallback? Function(MiniplayerController) _snapTo(PanelState state) =>
    (controller) => () => controller.animateToHeight(state: state);

void main() {
  testWidgets('tap does nothing without tap callbacks', (tester) async {
    final controller = await _pumpMiniplayer(tester);

    await _tapPanel(tester);
    expect(_panelHeight(tester), _minHeight);

    controller.animateToHeight(state: PanelState.MAX);
    await tester.pumpAndSettle();
    await _tapPanel(tester);
    expect(_panelHeight(tester), _maxHeight);
  });

  testWidgets('each tap callback runs only in its own state', (tester) async {
    await _pumpMiniplayer(
      tester,
      onTapWhenMinimized: _snapTo(PanelState.MAX),
      onTapWhenExpanded: _snapTo(PanelState.MIN),
    );

    await _tapPanel(tester);
    expect(_panelHeight(tester), _maxHeight);

    await _tapPanel(tester);
    expect(_panelHeight(tester), _minHeight);
  });

  testWidgets('expanded panel stays open when only minimized tap is set', (
    tester,
  ) async {
    await _pumpMiniplayer(tester, onTapWhenMinimized: _snapTo(PanelState.MAX));

    await _tapPanel(tester);
    await _tapPanel(tester);
    expect(_panelHeight(tester), _maxHeight);
  });

  testWidgets('onHeightChanged reports the height until it settles', (
    tester,
  ) async {
    final heights = <double>[];
    final controller = await _pumpMiniplayer(
      tester,
      onHeightChanged: heights.add,
    );

    controller.animateToHeight(state: PanelState.MAX);
    await tester.pumpAndSettle();

    expect(heights, isNotEmpty);
    expect(heights.last, _maxHeight);
  });
}
