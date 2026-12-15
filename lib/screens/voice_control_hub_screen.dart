import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state/app_state.dart';
import '../utils/app_feedback.dart';
import '../voice/floating_voice_bridge.dart';
import '../voice_sdk/voice_sdk.dart';

/// Gen-Z dark Control Hub for hybrid AI Voice (in-app SDK + system bubble).
class VoiceControlHubScreen extends StatefulWidget {
  const VoiceControlHubScreen({super.key});

  @override
  State<VoiceControlHubScreen> createState() => _VoiceControlHubScreenState();
}

class _VoiceControlHubScreenState extends State<VoiceControlHubScreen> {
  static const _geminiKeyPref = 'gemini_voice_api_key_v1';

  final _searchCtrl = TextEditingController();
  final _geminiCtrl = TextEditingController();
  late final AiVoiceController _controller;

  bool _micOk = false;
  bool _overlayOk = false;
  bool _a11yOk = false;
  bool _bubbleOn = false;
  bool _useGemini = false;
  String _demoLog = 'Say “search neon sneakers” or “order 2 pizza”.';
  String _lastOrder = '—';

  @override
  void initState() {
    super.initState();
    _controller = AiVoiceController(speakConfirmation: true);
    _controller.onSearch = (q) {
      setState(() {
        _searchCtrl.text = q;
        _demoLog = 'In-app SEARCH → “$q”';
      });
    };
    _controller.onOrder = (item, qty) {
      setState(() {
        _lastOrder = qty == null || qty.isEmpty ? item : '$qty × $item';
        _demoLog = 'In-app ORDER → $_lastOrder';
      });
    };
    _controller.onNavigate = (dest) {
      setState(() => _demoLog = 'NAVIGATE → $dest');
      FloatingVoiceBridge.executeExternalCommand(
        targetApp: 'maps',
        action: 'navigate',
        query: dest,
      );
    };
    _controller.onOpenApp = (app) {
      setState(() => _demoLog = 'OPEN_APP → $app');
      FloatingVoiceBridge.executeExternalCommand(
        targetApp: app,
        action: 'open',
        query: '',
      );
    };
    _controller.onCommand = (cmd) {
      final app = cmd.targetApp;
      if (app != null &&
          app != 'ridesaathi' &&
          (cmd.intent == VoiceCommandIntent.search ||
              cmd.intent == VoiceCommandIntent.order)) {
        final q = cmd.quantity == null || cmd.quantity!.isEmpty
            ? cmd.query
            : '${cmd.quantity} ${cmd.query}';
        FloatingVoiceBridge.executeExternalCommand(
          targetApp: app,
          action: cmd.intent.name,
          query: q,
        );
        setState(() {
          _demoLog =
              'External ${cmd.intent.name.toUpperCase()} → $app · ${cmd.query}';
        });
      }
    };
    _refreshPermissions();
    _loadGeminiKey();
  }

  Future<void> _loadGeminiKey() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString(_geminiKeyPref) ?? '';
    _geminiCtrl.text = key;
    _controller.geminiApiKey = key;
    if (mounted) setState(() {});
  }

  Future<void> _saveGeminiKey(String key) async {
    _controller.geminiApiKey = key;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_geminiKeyPref, key.trim());
  }

  Future<void> _refreshPermissions() async {
    final mic = await Permission.microphone.status;
    final map = await FloatingVoiceBridge.checkPermissions();
    final bubble = await FloatingVoiceBridge.isBubbleRunning();
    if (!mounted) return;
    setState(() {
      _micOk = mic.isGranted;
      _overlayOk = map['overlay'] ?? false;
      _a11yOk = map['accessibility'] ?? false;
      _bubbleOn = bubble || context.read<AppState>().floatingVoiceEnabled;
    });
  }

  Future<void> _toggleBubble(bool enable) async {
    final state = context.read<AppState>();
    if (!enable) {
      await FloatingVoiceBridge.stopFloatingBubble();
      if (!mounted) return;
      state.setFloatingVoiceEnabled(false);
      setState(() => _bubbleOn = false);
      showAppSnack(context, 'Floating bubble stopped');
      return;
    }
    if (!_overlayOk) {
      await FloatingVoiceBridge.requestOverlayPermission();
      await _refreshPermissions();
      if (!mounted) return;
      if (!_overlayOk) {
        showAppSnack(context, 'Allow Display over other apps, then retry');
        return;
      }
    }
    final ok = await FloatingVoiceBridge.startFloatingBubble();
    if (!mounted) return;
    if (!ok) {
      showAppSnack(context, 'Could not start floating bubble');
      return;
    }
    state.setFloatingVoiceEnabled(true);
    setState(() => _bubbleOn = true);
    if (!_a11yOk) {
      showAppSnack(
        context,
        'Enable RideSaathi Accessibility for Swiggy/Amazon typing',
      );
    } else {
      showAppSnack(context, 'Floating AI bubble on');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _searchCtrl.dispose();
    _geminiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF0F172A);
    const lime = Color(0xFFC6F432);

    return Theme(
      data: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: navy,
        colorScheme: const ColorScheme.dark(
          primary: lime,
          onPrimary: navy,
          surface: Color(0xFF1E293B),
        ),
      ),
      child: Scaffold(
        backgroundColor: navy,
        appBar: AppBar(
          backgroundColor: navy,
          title: const Text(
            'AI Voice Control Hub',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          actions: [
            IconButton(
              tooltip: 'Refresh permissions',
              onPressed: _refreshPermissions,
              icon: const Icon(Icons.refresh_rounded, color: lime),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          children: [
            const Text(
              'Hybrid assistant · in-app SDK + system bubble',
              style: TextStyle(color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 16),
            _PermCard(
              title: 'Microphone',
              ok: _micOk,
              subtitle: _micOk ? 'Granted' : 'Needed for speech recognition',
              onEnable: () async {
                await Permission.microphone.request();
                await _refreshPermissions();
              },
            ),
            _PermCard(
              title: 'Display over other apps',
              ok: _overlayOk,
              subtitle: _overlayOk ? 'Granted' : 'Required for floating bubble',
              onEnable: () async {
                await FloatingVoiceBridge.requestOverlayPermission();
                await Future<void>.delayed(const Duration(milliseconds: 600));
                await _refreshPermissions();
              },
            ),
            _PermCard(
              title: 'Accessibility service',
              ok: _a11yOk,
              subtitle: _a11yOk
                  ? 'Enabled · can type in Swiggy / Amazon / …'
                  : 'Enable RideSaathi AI Voice in Accessibility',
              onEnable: () async {
                await FloatingVoiceBridge.openAccessibilitySettings();
                await Future<void>.delayed(const Duration(milliseconds: 800));
                await _refreshPermissions();
              },
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'System-Wide Floating Bubble',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Draggable mic over other apps',
                          style: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _bubbleOn,
                    activeThumbColor: navy,
                    activeTrackColor: lime,
                    onChanged: _toggleBubble,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Optional Gemini Flash',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            const SizedBox(height: 6),
            const Text(
              'Leave blank for free local Hinglish parser. Paste a Gemini API key to upgrade hard utterances.',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _geminiCtrl,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Gemini API key (optional)',
                hintStyle: const TextStyle(color: Color(0xFF64748B)),
                filled: true,
                fillColor: const Color(0xFF1E293B),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFF334155)),
                ),
              ),
              onChanged: (v) {
                _saveGeminiKey(v);
                setState(() {});
              },
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Use Gemini when local parse is weak'),
              value: _useGemini && _geminiCtrl.text.trim().isNotEmpty,
              activeTrackColor: lime,
              onChanged: (v) {
                setState(() {
                  _useGemini = v;
                  _controller.useGemini = v;
                });
              },
            ),
            const SizedBox(height: 12),
            const Text(
              'In-App SDK Demo',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _searchCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Mock store search…',
                      hintStyle: const TextStyle(color: Color(0xFF64748B)),
                      filled: true,
                      fillColor: navy,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: IconButton(
                        tooltip: 'Voice search',
                        onPressed: () => _controller.toggleListen(),
                        icon: const Icon(Icons.mic_rounded, color: lime),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Last order: $_lastOrder',
                    style: const TextStyle(
                      color: lime,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _demoLog,
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: AiVoiceMicButton(
                      size: 64,
                      controller: _controller,
                      showTranscriptChip: true,
                      tooltip: 'Tap to speak',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermCard extends StatelessWidget {
  const _PermCard({
    required this.title,
    required this.ok,
    required this.subtitle,
    required this.onEnable,
  });

  final String title;
  final bool ok;
  final String subtitle;
  final VoidCallback onEnable;

  @override
  Widget build(BuildContext context) {
    const lime = Color(0xFFC6F432);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: ok ? lime.withValues(alpha: 0.45) : const Color(0xFF334155),
        ),
      ),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            color: ok ? lime : const Color(0xFF94A3B8),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (!ok)
            TextButton(
              onPressed: onEnable,
              child: const Text(
                'Enable',
                style: TextStyle(color: lime, fontWeight: FontWeight.w900),
              ),
            ),
        ],
      ),
    );
  }
}
