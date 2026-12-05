import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mysphere/features/auth/presentation/providers/auth_provider.dart';

void main() {
  test('a dismissed Google sheet stays silent', () {
    expect(
      googleSignInErrorMessage(
        const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
      ),
      isNull,
    );
    expect(
      googleSignInErrorMessage(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.canceled,
          description: 'The user canceled the sign-in flow.',
        ),
      ),
      isNull,
    );
  });

  test('a rejected Google sign-in shows the reason', () {
    expect(
      googleSignInErrorMessage(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.canceled,
          description: 'access_denied',
        ),
      ),
      'Google sign-in failed: access_denied',
    );
    expect(
      googleSignInErrorMessage(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.providerConfigurationError,
          description: 'Developer error 10',
        ),
      ),
      'Google sign-in failed: Developer error 10',
    );
  });
}
