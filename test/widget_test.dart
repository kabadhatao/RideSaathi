import 'package:flutter_test/flutter_test.dart';
import 'package:viberide_app/main.dart';

void main() {
  testWidgets('RideSaathi app boots to Explore shell', (tester) async {
    await tester.pumpWidget(const VibeRideApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('RideSaathi'), findsOneWidget);
    expect(find.text('Explore'), findsWidgets);
    expect(find.text('Inbox'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
