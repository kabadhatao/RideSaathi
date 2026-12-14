import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viberide_app/main.dart';
import 'package:viberide_app/state/app_state.dart';

void main() {
  testWidgets('RideSaathi app boots to Explore shell', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final appState = AppState();
    await Future.wait([
      appState.loadGarageVehicles(),
      appState.loadProfileData(),
    ]);

    await tester.pumpWidget(VibeRideApp(appState: appState));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));

    expect(find.text('RideSaathi'), findsOneWidget);
    expect(find.text('Explore'), findsWidgets);
    expect(find.text('Inbox'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
