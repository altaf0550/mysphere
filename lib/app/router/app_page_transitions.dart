import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mysphere/app/theme/app_motion.dart';

/// Page builders for the router.
///
/// Every route used to restate the same `SlideTransition` inline, which meant
/// fifteen copies of one animation and no way to change the app's navigation
/// feel in one place. A route now declares what kind of move it is — a forward
/// push, a modal, a tab switch — and the timing comes from [AppMotion].

/// Forward navigation to a detail screen.
///
/// The incoming page slides in from the trailing edge while the outgoing one
/// drifts the other way and dims. That parallax is what tells you the old
/// screen is still behind this one, waiting for you to come back.
CustomTransitionPage<T> appPushPage<T>({
  required Widget child,
  LocalKey? key,
  String? name,
}) {
  return CustomTransitionPage<T>(
    key: key,
    name: name,
    child: child,
    transitionDuration: AppMotion.slow,
    reverseTransitionDuration: AppMotion.normal,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return _Parallax(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        begin: const Offset(1, 0),
        child: child,
      );
    },
  );
}

/// Full-screen forms and anything that reads as "on top of" the current
/// screen. Rises from the bottom, which matches how the bottom sheets behave.
CustomTransitionPage<T> appModalPage<T>({
  required Widget child,
  LocalKey? key,
  String? name,
}) {
  return CustomTransitionPage<T>(
    key: key,
    name: name,
    child: child,
    transitionDuration: AppMotion.slow,
    reverseTransitionDuration: AppMotion.normal,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return _Parallax(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        begin: const Offset(0, 1),
        // A modal covers the page rather than displacing it, so the page
        // underneath stays put.
        parallaxFactor: 0,
        child: child,
      );
    },
  );
}

/// Tab switches.
///
/// Fade-through rather than a slide: sibling tabs have no left-or-right
/// relationship, so sliding between them implies an order that is not there.
/// The outgoing tab clears out before the incoming one arrives, so the two
/// never cross-dissolve into a muddy overlap.
CustomTransitionPage<T> appTabPage<T>({
  required Widget child,
  LocalKey? key,
  String? name,
}) {
  return CustomTransitionPage<T>(
    key: key,
    name: name,
    child: child,
    transitionDuration: AppMotion.normal,
    reverseTransitionDuration: AppMotion.normal,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        // Hold at zero for the first 30%, so this tab waits for the last one
        // to finish leaving.
        opacity: CurvedAnimation(
          parent: animation,
          curve: const Interval(0.3, 1.0, curve: Curves.easeOut),
        ),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(
            CurvedAnimation(
              parent: animation,
              curve: const Interval(0.3, 1.0, curve: AppMotion.enter),
            ),
          ),
          child: child,
        ),
      );
    },
  );
}

/// A page sliding in over one that shifts the opposite way and dims.
class _Parallax extends StatelessWidget {
  const _Parallax({
    required this.animation,
    required this.secondaryAnimation,
    required this.begin,
    required this.child,
    this.parallaxFactor = 0.28,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;

  /// Where the incoming page starts, in screen-fractions.
  final Offset begin;

  /// How far the outgoing page travels, relative to [begin]. Zero pins it.
  final double parallaxFactor;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final incoming = Tween<Offset>(begin: begin, end: Offset.zero).animate(
      CurvedAnimation(
        parent: animation,
        curve: AppMotion.enter,
        reverseCurve: AppMotion.exit,
      ),
    );

    final outgoing =
        Tween<Offset>(begin: Offset.zero, end: -begin * parallaxFactor).animate(
          CurvedAnimation(
            parent: secondaryAnimation,
            curve: AppMotion.enter,
            reverseCurve: AppMotion.exit,
          ),
        );

    return SlideTransition(
      position: outgoing,
      child: FadeTransition(
        // Dims once something covers this page, so the layer underneath reads
        // as recessed rather than merely offset.
        opacity: Tween<double>(begin: 1.0, end: 0.7).animate(
          CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOut),
        ),
        child: SlideTransition(
          position: incoming,
          child: FadeTransition(
            opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
              CurvedAnimation(
                parent: animation,
                // Opacity resolves well before the slide does, so the page is
                // solid while it is still settling rather than translucent all
                // the way in.
                curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
