import 'package:amana_pos/features/login/domain/user_error_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('userErrorText', () {
    test('strips the support line with code and request id', () {
      expect(
        userErrorText(
          'Plan limit reached (50/50).\n(limit_exceeded · req_3f9a)',
        ),
        'Plan limit reached (50/50).',
      );
    });

    test('strips a bare code or HTTP line', () {
      expect(userErrorText('Wrong code.\n(INVALID_OTP)'), 'Wrong code.');
      expect(userErrorText('Server error\n(HTTP 502)'), 'Server error');
      expect(userErrorText('Offline\n(NETWORK_ERROR)'), 'Offline');
    });

    test('keeps a message whose own text ends in parentheses', () {
      expect(userErrorText('Limit reached (50/50)'), 'Limit reached (50/50)');
    });

    test('null or empty means "show the localised fallback"', () {
      expect(userErrorText(null), isNull);
      expect(userErrorText('   '), isNull);
      expect(userErrorText('\n(INVALID_OTP)'), isNull);
    });
  });
}
