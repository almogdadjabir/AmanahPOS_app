import 'package:amana_pos/features/login/domain/login_country.dart';
import 'package:amana_pos/features/login/domain/phone_normalizer.dart';
import 'package:amana_pos/features/login/presentation/widgets/phone_group_formatter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const sd = LoginCountry.sudan;
  const ae = LoginCountry.uae;

  group('parsePhone', () {
    final cases = <(String, LoginCountry, String)>[
      ('912776979', sd, '+249912776979'),
      ('0912776979', sd, '+249912776979'),
      ('+249912776979', sd, '+249912776979'),
      ('00249912776979', sd, '+249912776979'),
      ('٠٩١٢٧٧٦٩٧٩', sd, '+249912776979'),
      ('۰۹۱۲۷۷۶۹۷۹', sd, '+249912776979'),
      ('+٢٤٩ ٩١٢-٧٧٦ ٩٧٩', sd, '+249912776979'),
      ('544097335', ae, '+971544097335'),
      ('0544097335', ae, '+971544097335'),
      ('+971544097335', ae, '+971544097335'),
    ];
    for (final (input, country, expected) in cases) {
      test('$input -> $expected', () {
        final p = parsePhone(input, country);
        expect(p.isValid, isTrue);
        expect(p.e164(country), expected);
      });
    }

    test('incomplete and over-long numbers are invalid, never truncated', () {
      expect(parsePhone('91277', sd).isValid, isFalse);
      final long = parsePhone('91277697912', sd);
      expect(long.isValid, isFalse);
      expect(long.national, '91277697912');
    });

    test('another country code is reported, not silently accepted', () {
      final p = parsePhone('+971544097335', sd);
      expect(p.isValid, isFalse);
      expect(p.otherCountry, ae);
      expect(parsePhone('+249912776979', ae).otherCountry, sd);
    });
  });

  group('PhoneGroupFormatter', () {
    TextEditingValue run(String text, LoginCountry c) =>
        PhoneGroupFormatter(() => c).formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          ),
        );

    test('pasted international number is grouped without its code', () {
      expect(run('+249912776979', sd).text, '912 776 979');
    });
    test('Arabic digits become ASCII', () {
      expect(run('٩١٢٧٧٦٩٧٩', sd).text, '912 776 979');
    });
    test('a typed leading zero stays visible', () {
      expect(run('0', sd).text, '0');
      expect(run('0912776979', sd).text, '0912 776 979');
    });
    test('foreign code is kept, not stripped or switched', () {
      expect(run('+971544097335', sd).text, '+971544097335');
    });
  });
}
