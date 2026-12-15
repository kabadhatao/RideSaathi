import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../utils/app_feedback.dart';
import '../voice_sdk/voice_sdk.dart';
import 'floating_voice_bridge.dart';

/// RideSaathi-specific mapping from [VoiceCommand] → AppState / navigation.
class RideSaathiVoiceHandler {
  const RideSaathiVoiceHandler._();

  static Future<void> handle(
    BuildContext context,
    VoiceCommand cmd, {
    bool fromOverlay = false,
  }) async {
    if (!context.mounted) return;
    final state = context.read<AppState>();

    switch (cmd.intent) {
      case VoiceIntent.searchRide:
        state.applyVoiceSearch(
          destination: cmd.destination,
          origin: cmd.origin,
          vehicleType: cmd.vehicleType ?? 'all',
          instant: false,
        );
        state.setShellIndex(0);
        showAppSnack(
          context,
          cmd.hasDestination
              ? 'Voice · search ${cmd.destination}'
              : 'Voice · open search',
        );
        break;

      case VoiceIntent.instantRide:
        state.applyVoiceSearch(
          destination: cmd.destination,
          origin: cmd.origin,
          vehicleType: cmd.vehicleType == 'car' || cmd.vehicleType == 'bike'
              ? cmd.vehicleType
              : 'all',
          instant: true,
        );
        state.setShellIndex(0);
        showAppSnack(
          context,
          cmd.hasDestination
              ? 'Voice · Instant to ${cmd.destination}'
              : 'Voice · Instant mode',
        );
        break;

      case VoiceIntent.publishRide:
        state.applyVoicePublish(
          destination: cmd.destination,
          origin: cmd.origin,
          vehicleType: cmd.vehicleType ?? 'car',
        );
        state.setShellIndex(1);
        showAppSnack(context, 'Voice · Publish ride');
        break;

      case VoiceIntent.openTab:
        _openTab(state, cmd.tab);
        showAppSnack(context, 'Voice · ${cmd.tab ?? 'home'}');
        break;

      case VoiceIntent.externalAction:
        if (fromOverlay || state.floatingVoiceEnabled) {
          await FloatingVoiceBridge.launchExternal(
            app: cmd.externalApp,
            query: cmd.externalQuery,
          );
        } else {
          showAppSnack(
            context,
            'Enable floating AI Voice in Profile for outside-app actions',
          );
        }
        break;

      case VoiceIntent.unknown:
        showAppSnack(context, "Didn't catch that — try again");
        break;
    }
  }

  static void _openTab(AppState state, String? tab) {
    switch (tab) {
      case 'rides':
        state.setShellIndex(2);
        break;
      case 'profile':
        state.setShellIndex(4);
        break;
      case 'publish':
        state.setShellIndex(1);
        break;
      case 'inbox':
        state.setShellIndex(3);
        break;
      case 'instant':
        state.setVehicleFilter('instant');
        state.setShellIndex(0);
        state.applyVoiceSearch(instant: true);
        break;
      case 'search':
      default:
        state.setShellIndex(0);
        break;
    }
  }
}
