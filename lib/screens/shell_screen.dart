import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../voice/floating_voice_bridge.dart';
import '../voice/ridesaathi_voice_handler.dart';
import '../voice_sdk/voice_sdk.dart';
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
  void initState() {
    super.initState();
    // Floating bubble → Flutter (when app process is alive).
    FloatingVoiceBridge.setMethodCallHandler((call) async {
      if (call.method == 'onOverlayTranscript') {
        final text = (call.arguments as Map?)?['text'] as String? ?? '';
        if (text.trim().isEmpty || !mounted) return null;
        await _handleOverlayTranscript(text);
      }
      return null;
    });
    // Restore system bubble if user left it enabled.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final state = context.read<AppState>();
      if (!state.floatingVoiceEnabled) return;
      final canDraw = await FloatingVoiceBridge.canDrawOverlays();
      if (!canDraw || !mounted) return;
      await FloatingVoiceBridge.startBubble();
    });
  }

  Future<void> _handleOverlayTranscript(String text) async {
    // Prefer RideSaathi ride intents; route true external apps via automation.
    final rideCmd = const RideIntentParser().parse(text, allowExternal: true);
    if (rideCmd.intent == VoiceIntent.externalAction) {
      await FloatingVoiceBridge.executeExternalCommand(
        targetApp: rideCmd.externalApp,
        action: 'search',
        query: rideCmd.externalQuery ?? '',
      );
      return;
    }
    if (rideCmd.intent != VoiceIntent.unknown) {
      if (!mounted) return;
      await RideSaathiVoiceHandler.handle(
        context,
        rideCmd,
        fromOverlay: true,
      );
      return;
    }

    final generic = await IntentParserService().parse(text);
    if (generic.intent == VoiceCommandIntent.unknown) {
      if (!mounted) return;
      await RideSaathiVoiceHandler.handle(
        context,
        rideCmd,
        fromOverlay: true,
      );
      return;
    }

    final q = generic.quantity == null || generic.quantity!.isEmpty
        ? generic.query
        : '${generic.quantity} ${generic.query}';
    await FloatingVoiceBridge.executeExternalCommand(
      targetApp: generic.targetApp ??
          (generic.intent == VoiceCommandIntent.navigate ? 'maps' : null),
      action: generic.intent == VoiceCommandIntent.openApp
          ? 'open'
          : generic.intent.name,
      query: q,
    );
  }

  @override
  void dispose() {
    FloatingVoiceBridge.setMethodCallHandler(null);
    super.dispose();
  }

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
