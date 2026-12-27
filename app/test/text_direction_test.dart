import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/text_direction.dart';

void main() {
  Future<TextAlign> alignUnder(WidgetTester tester, TextDirection direction) async {
    late TextAlign result;
    await tester.pumpWidget(Directionality(
      textDirection: direction,
      child: Builder(builder: (context) {
        result = endAlignedText(context);
        return const SizedBox();
      }),
    ));
    return result;
  }

  testWidgets('an Arabic page pins the value to its left edge', (tester) async {
    expect(await alignUnder(tester, TextDirection.rtl), TextAlign.left);
  });

  testWidgets('an English page pins it to its right edge', (tester) async {
    expect(await alignUnder(tester, TextDirection.ltr), TextAlign.right);
  });
}
