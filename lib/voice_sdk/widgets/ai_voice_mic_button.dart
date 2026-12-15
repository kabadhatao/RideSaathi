import 'package:flutter/material.dart';

import '../controllers/ai_voice_controller.dart';
import '../models/voice_command.dart';
import '../models/voice_command_model.dart';
import '../services/voice_session.dart';

/// Compact circular AI mic — header / inline / Control Hub.
///
/// **Plug-and-play (generic SDK):** pass [onSearch] / [onOrder] (and optional
/// navigate/openApp). Uses [IntentParserService] under the hood.
///
/// **RideSaathi legacy:** pass [onCommandParsed] for ride-specific intents.
class AiVoiceMicButton extends StatefulWidget {
  const AiVoiceMicButton({
    super.key,
    this.onCommandParsed,
    this.onSearch,
    this.onOrder,
    this.onNavigate,
    this.onOpenApp,
    this.onCommandModel,
    this.controller,
    this.allowExternal = false,
    this.speakConfirmation = true,
    this.size = 46,
    this.tooltip = 'AI Voice',
    this.showTranscriptChip = true,
  });

  /// Ride-specific callback (existing RideSaathi screens).
  final ValueChanged<VoiceCommand>? onCommandParsed;

  /// Generic in-app SDK callbacks.
  final VoiceSearchCallback? onSearch;
  final VoiceOrderCallback? onOrder;
  final VoiceNavigateCallback? onNavigate;
  final VoiceOpenAppCallback? onOpenApp;
  final ValueChanged<VoiceCommandModel>? onCommandModel;

  /// Optional shared controller (Control Hub). If null, a local one is created
  /// when generic callbacks are provided.
  final AiVoiceController? controller;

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

  VoiceSession? _rideSession;
  AiVoiceController? _ownedController;
  late final AnimationController _pulse;
  String _overlay = '';
  bool _listening = false;
  bool _busy = false;

  bool get _useGenericSdk =>
      widget.onSearch != null ||
      widget.onOrder != null ||
      widget.onNavigate != null ||
      widget.onOpenApp != null ||
      widget.onCommandModel != null ||
      widget.controller != null;

  AiVoiceController? get _controller =>
      widget.controller ?? _ownedController;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (_useGenericSdk) {
      if (widget.controller == null) {
        _ownedController = AiVoiceController(
          speakConfirmation: widget.speakConfirmation,
        );
      }
      _wireController(_controller!);
    } else {
      _rideSession = VoiceSession(allowExternal: widget.allowExternal);
    }
  }

  void _wireController(AiVoiceController c) {
    c.speakConfirmation = widget.speakConfirmation;
    if (widget.onSearch != null) c.onSearch = widget.onSearch;
    if (widget.onOrder != null) c.onOrder = widget.onOrder;
    if (widget.onNavigate != null) c.onNavigate = widget.onNavigate;
    if (widget.onOpenApp != null) c.onOpenApp = widget.onOpenApp;
    final priorOnCommand = c.onCommand;
    c.onCommand = (cmd) {
      priorOnCommand?.call(cmd);
      widget.onCommandModel?.call(cmd);
      if (!mounted) return;
      setState(() {
        _listening = false;
        _overlay = cmd.speakableSummary;
      });
      _pulse.stop();
      _pulse.reset();
      Future<void>.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => _overlay = '');
      });
    };
    c.addListener(_onControllerTick);
  }

  void _onControllerTick() {
    final c = _controller;
    if (c == null || !mounted) return;
    setState(() {
      _listening = c.listening;
      _overlay = c.transcript;
    });
    if (c.listening && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
    if (!c.listening && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.reset();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _controller?.removeListener(_onControllerTick);
    _ownedController?.dispose();
    _rideSession?.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_busy) return;
    if (_useGenericSdk) {
      final c = _controller!;
      setState(() => _busy = true);
      await c.toggleListen();
      if (mounted) setState(() => _busy = false);
      return;
    }

    // RideSaathi legacy path.
    final session = _rideSession!;
    if (_listening) {
      await session.stopListening();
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

    await session.startListening(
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
          await session.speak(cmd.speakableSummary);
        }
        widget.onCommandParsed?.call(cmd);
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
      _listening = session.listening;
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
            constraints: const BoxConstraints(maxWidth: 220),
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: _navy.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _lime.withValues(alpha: 0.45)),
            ),
            child: Text(
              _overlay,
              maxLines: 3,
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
              width: size + 10,
              height: size + 10,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (_listening)
                    AnimatedBuilder(
                      animation: _pulse,
                      builder: (context, _) {
                        final t = _pulse.value;
                        return Container(
                          width: size + t * 12,
                          height: size + t * 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _lime.withValues(alpha: 0.55 - t * 0.3),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _lime.withValues(alpha: 0.28 + t * 0.22),
                                blurRadius: 8 + t * 12,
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
