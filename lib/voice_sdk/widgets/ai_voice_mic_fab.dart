import 'package:flutter/material.dart';

import '../models/voice_command.dart';
import '../services/voice_session.dart';

/// Gen-Z animated floating mic — copy with `voice_sdk/` into any Flutter app.
///
/// Host apps handle navigation via [onCommandParsed]; this widget never imports
/// app-specific state (no GlobalKeys, no Provider).
class AiVoiceMicFab extends StatefulWidget {
  const AiVoiceMicFab({
    super.key,
    required this.onCommandParsed,
    this.allowExternal = false,
    this.bottomOffset = 96,
    this.speakConfirmation = true,
    this.tooltip = 'AI Voice',
  });

  final ValueChanged<VoiceCommand> onCommandParsed;
  final bool allowExternal;
  final double bottomOffset;
  final bool speakConfirmation;
  final String tooltip;

  @override
  State<AiVoiceMicFab> createState() => _AiVoiceMicFabState();
}

class _AiVoiceMicFabState extends State<AiVoiceMicFab>
    with SingleTickerProviderStateMixin {
  late final VoiceSession _session;
  late final AnimationController _pulse;
  String _overlay = '';
  bool _listening = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _session = VoiceSession(allowExternal: widget.allowExternal);
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    _session.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_busy) return;
    if (_listening) {
      await _session.stopListening();
      if (!mounted) return;
      setState(() {
        _listening = false;
        _overlay = '';
      });
      _pulse.stop();
      _pulse.reset();
      return;
    }

    setState(() {
      _busy = true;
      _overlay = 'Listening…';
    });

    await _session.startListening(
      onTranscript: (text, isFinal) {
        if (!mounted) return;
        setState(() => _overlay = text.isEmpty ? 'Listening…' : text);
      },
      onCommand: (cmd) async {
        if (!mounted) return;
        setState(() {
          _listening = false;
          _busy = false;
          _overlay = cmd.speakableSummary;
        });
        _pulse.stop();
        _pulse.reset();
        if (widget.speakConfirmation) {
          await _session.speak(cmd.speakableSummary);
        }
        widget.onCommandParsed(cmd);
        await Future<void>.delayed(const Duration(milliseconds: 1400));
        if (mounted) setState(() => _overlay = '');
      },
      onError: (msg) {
        if (!mounted) return;
        setState(() {
          _listening = false;
          _busy = false;
          _overlay = msg;
        });
        _pulse.stop();
        _pulse.reset();
      },
    );

    if (!mounted) return;
    setState(() {
      _listening = _session.listening;
      _busy = false;
    });
    if (_listening) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0B1120) : const Color(0xFF0F172A);
    final lime = const Color(0xFFC8FF00);

    return Positioned(
      right: 18,
      bottom: widget.bottomOffset,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_overlay.isNotEmpty)
            Container(
              constraints: const BoxConstraints(maxWidth: 240),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: bg.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: lime.withValues(alpha: 0.45)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Text(
                _overlay,
                style: TextStyle(
                  color: lime,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  height: 1.3,
                ),
              ),
            ),
          GestureDetector(
            onTap: _toggle,
            child: SizedBox(
              width: 64,
              height: 64,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (_listening)
                    AnimatedBuilder(
                      animation: _pulse,
                      builder: (context, _) {
                        final t = _pulse.value;
                        return Container(
                          width: 54 + t * 18,
                          height: 54 + t * 18,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: lime.withValues(alpha: 0.55 - t * 0.35),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: lime.withValues(alpha: 0.35 + t * 0.25),
                                blurRadius: 12 + t * 16,
                                spreadRadius: t * 2,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  Tooltip(
                    message: widget.tooltip,
                    child: Material(
                      color: _listening ? lime : bg,
                      shape: const CircleBorder(),
                      elevation: 8,
                      shadowColor: lime.withValues(alpha: 0.4),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _toggle,
                        child: SizedBox(
                          width: 56,
                          height: 56,
                          child: Icon(
                            _listening ? Icons.graphic_eq_rounded : Icons.mic_rounded,
                            color: _listening ? bg : lime,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
