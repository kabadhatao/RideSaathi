import 'package:flutter/material.dart';

import '../models/voice_command.dart';
import '../services/voice_session.dart';

/// Compact circular AI mic — header / inline field use (no bottom FAB).
///
/// Navy `#0F172A` + lime `#C6F432`. Copy with `voice_sdk/` into any Flutter app.
class AiVoiceMicButton extends StatefulWidget {
  const AiVoiceMicButton({
    super.key,
    required this.onCommandParsed,
    this.allowExternal = false,
    this.speakConfirmation = true,
    this.size = 46,
    this.tooltip = 'AI Voice',
    this.showTranscriptChip = true,
  });

  final ValueChanged<VoiceCommand> onCommandParsed;
  final bool allowExternal;
  final bool speakConfirmation;
  final double size;
  final String tooltip;
  final bool showTranscriptChip;

  @override
  State<AiVoiceMicButton> createState() => _AiVoiceMicButtonState();
}

class _AiVoiceMicButtonState extends State<AiVoiceMicButton>
    with SingleTickerProviderStateMixin {
  static const _navy = Color(0xFF0F172A);
  static const _lime = Color(0xFFC6F432);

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
        await Future<void>.delayed(const Duration(milliseconds: 1200));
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
    if (_listening) _pulse.repeat(reverse: true);
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final iconSize = size * 0.48;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (widget.showTranscriptChip && _overlay.isNotEmpty)
          Container(
            constraints: const BoxConstraints(maxWidth: 200),
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: _navy.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _lime.withValues(alpha: 0.45)),
            ),
            child: Text(
              _overlay,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _lime,
                fontWeight: FontWeight.w700,
                fontSize: 11,
                height: 1.25,
              ),
            ),
          ),
        Tooltip(
          message: widget.tooltip,
          child: GestureDetector(
            onTap: _toggle,
            child: SizedBox(
              width: size + 8,
              height: size + 8,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (_listening)
                    AnimatedBuilder(
                      animation: _pulse,
                      builder: (context, _) {
                        final t = _pulse.value;
                        return Container(
                          width: size + t * 10,
                          height: size + t * 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _lime.withValues(alpha: 0.5 - t * 0.3),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _lime.withValues(alpha: 0.28 + t * 0.2),
                                blurRadius: 8 + t * 10,
                                spreadRadius: t,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  Material(
                    color: _listening ? _lime : _navy,
                    shape: const CircleBorder(),
                    elevation: 2,
                    shadowColor: _lime.withValues(alpha: 0.35),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _toggle,
                      child: SizedBox(
                        width: size,
                        height: size,
                        child: Icon(
                          _listening
                              ? Icons.graphic_eq_rounded
                              : Icons.mic_rounded,
                          color: _listening ? _navy : _lime,
                          size: iconSize,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
