import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Cream and Ink match the native splash, so the first Flutter frame does not
/// flash the app background.
const mpaiseCream = Color(0xFFFFF8EC);
const mpaiseInk = Color(0xFF161A2E);

enum MpaiseMotion { splash, button, loader }

String mpaiseLottieAsset(MpaiseMotion motion, {required bool onDark}) {
  final name = switch (motion) {
    MpaiseMotion.splash => 'mpaise_splash',
    MpaiseMotion.button => 'mpaise_button_loader',
    MpaiseMotion.loader => 'mpaise_loader',
  };
  return 'assets/lottie/${onDark ? '${name}_on_dark' : name}.json';
}

/// How long the launch mark stays up. Reduced motion shows a still frame.
Duration mpaiseSplashHold(Duration animation, {required bool reduceMotion}) {
  if (reduceMotion) return const Duration(milliseconds: 400);
  return animation + const Duration(milliseconds: 300);
}

class MpaiseLottie extends StatelessWidget {
  const MpaiseLottie(
    this.motion, {
    super.key,
    required this.size,
    this.onDark,
    this.repeat = true,
    this.onLoaded,
  });

  final MpaiseMotion motion;
  final double size;

  /// Null follows the theme. Pass true on a dark or filled button.
  final bool? onDark;
  final bool repeat;
  final void Function(LottieComposition composition)? onLoaded;

  @override
  Widget build(BuildContext context) {
    final dark = onDark ?? Theme.of(context).brightness == Brightness.dark;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final animation = Lottie.asset(
      mpaiseLottieAsset(motion, onDark: dark),
      width: size,
      height: size,
      repeat: repeat && !reduce,
      animate: !reduce,
      onLoaded: onLoaded,
    );
    if (motion != MpaiseMotion.loader) return animation;
    return Semantics(label: 'Loading', liveRegion: true, child: animation);
  }
}

/// Launch mark. Plays once over Cream or Ink, then reveals [child].
class MpaiseSplashGate extends StatefulWidget {
  const MpaiseSplashGate({super.key, required this.child});

  final Widget child;

  @override
  State<MpaiseSplashGate> createState() => _MpaiseSplashGateState();
}

class _MpaiseSplashGateState extends State<MpaiseSplashGate> {
  var _visible = true;
  var _scheduled = false;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scheduled) return;
    _scheduled = true;
    final reduce = MediaQuery.disableAnimationsOf(context);
    _hold(
      reduce ? const Duration(milliseconds: 700) : const Duration(seconds: 4),
    );
  }

  void _hold(Duration duration) {
    if (!mounted || !_visible) return;
    _timer?.cancel();
    _timer = Timer(duration, _dismiss);
  }

  void _dismiss() {
    if (!mounted || !_visible) return;
    setState(() => _visible = false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Native splash follows the OS, not the in-app theme override.
    final onDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;

    return Stack(
      children: [
        ExcludeSemantics(excluding: _visible, child: widget.child),
        if (_visible)
          Positioned.fill(
            child: ColoredBox(
              color: onDark ? mpaiseInk : mpaiseCream,
              child: Center(
                child: MpaiseLottie(
                  MpaiseMotion.splash,
                  size: 280,
                  onDark: onDark,
                  repeat: false,
                  onLoaded: (composition) {
                    if (!mounted) return;
                    _hold(
                      mpaiseSplashHold(
                        composition.duration,
                        reduceMotion: MediaQuery.disableAnimationsOf(context),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }
}
