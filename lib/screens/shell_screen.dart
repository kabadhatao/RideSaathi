import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/glass_bottom_nav.dart';
import 'home_screen.dart';
import 'inbox_screen.dart';
import 'profile_screen.dart';
import 'publish_ride_screen.dart';
import 'your_rides_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  final _pages = const [
    HomeScreen(),
    PublishRideScreen(),
    YourRidesScreen(),
    InboxScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    // Only rebuild shell chrome when the tab index changes — never on
    // wallet/broadcast/admin notifies (those were recreating route
    // ancestors under Admin and causing InheritedElement asserts).
    final index = context.select<AppState, int>((s) => s.shellIndex);

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: index,
        children: _pages,
      ),
      bottomNavigationBar: GlassBottomNav(
        currentIndex: index,
        onTap: (i) => context.read<AppState>().setShellIndex(i),
      ),
    );
  }
}
