import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/shell_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final appState = AppState();
  await Future.wait([
    appState.loadGarageVehicles(),
    appState.loadProfileData(),
    appState.loadAdminSettings(),
  ]);
  AppColors.bind(appState.darkMode ? Brightness.dark : Brightness.light);
  _applySystemUi(appState.darkMode);

  runApp(VibeRideApp(appState: appState));
}

void _applySystemUi(bool dark) {
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor:
          dark ? const Color(0xFF0B1120) : AppColors.background,
      systemNavigationBarIconBrightness:
          dark ? Brightness.light : Brightness.dark,
    ),
  );
}

class VibeRideApp extends StatelessWidget {
  const VibeRideApp({super.key, required this.appState});

  final AppState appState;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>.value(
      value: appState,
      // Only rebuild MaterialApp when darkMode flips — every other
      // AppState notify (wallet, broadcast, KYC, …) must NOT recreate
      // the navigator/theme ancestors (InheritedElement assertion).
      child: Selector<AppState, bool>(
        selector: (_, state) => state.darkMode,
        builder: (context, dark, _) {
          AppColors.bind(dark ? Brightness.dark : Brightness.light);
          _applySystemUi(dark);

          return MaterialApp(
            title: 'RideSaathi',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            // Avoid mid-animation ink/splash GlobalKey collisions on theme flip.
            themeAnimationDuration: Duration.zero,
            home: const ShellScreen(),
          );
        },
      ),
    );
  }
}
