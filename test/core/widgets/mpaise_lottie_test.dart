import 'package:flutter_test/flutter_test.dart';
import 'package:mysphere/core/widgets/mpaise_lottie.dart';

void main() {
  test('dark backgrounds use the on-dark file', () {
    expect(
      mpaiseLottieAsset(MpaiseMotion.button, onDark: false),
      'assets/lottie/mpaise_button_loader.json',
    );
    expect(
      mpaiseLottieAsset(MpaiseMotion.splash, onDark: true),
      'assets/lottie/mpaise_splash_on_dark.json',
    );
    expect(
      mpaiseLottieAsset(MpaiseMotion.loader, onDark: true),
      'assets/lottie/mpaise_loader_on_dark.json',
    );
  });

  test('splash stays up for the animation unless motion is reduced', () {
    const animation = Duration(milliseconds: 2200);
    expect(
      mpaiseSplashHold(animation, reduceMotion: false),
      const Duration(milliseconds: 2500),
    );
    expect(
      mpaiseSplashHold(animation, reduceMotion: true),
      const Duration(milliseconds: 400),
    );
  });
}
