import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:madurai_ops/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('opens with Madurai_Ops demo role selection', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaduraiOpsApp()));
    await tester.pumpAndSettle();

    expect(find.text('Select Your Role'), findsOneWidget);
    expect(find.text('Corporation Worker'), findsOneWidget);
    expect(find.text('Administrator'), findsOneWidget);
  });
}
