import 'package:electradesk/core/geo/african_countries.dart';
import 'package:electradesk/core/geo/phone_validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PhoneValidation.validateNational', () {
    test('CM requires 9 digits', () {
      final cm = AfricanCountries.byCode('CM')!;
      expect(
        PhoneValidation.validateNational(country: cm, nationalNumberRaw: '699123456').isValid,
        true,
      );
      expect(
        PhoneValidation.validateNational(country: cm, nationalNumberRaw: '69912345').isValid,
        false,
      );
      expect(
        PhoneValidation.validateNational(country: cm, nationalNumberRaw: '699-123-456').isValid,
        true,
      );
    });

    test('CI requires 10 digits', () {
      final ci = AfricanCountries.byCode('CI')!;
      expect(
        PhoneValidation.validateNational(country: ci, nationalNumberRaw: '0102030405').isValid,
        true,
      );
      expect(
        PhoneValidation.validateNational(country: ci, nationalNumberRaw: '010203040').isValid,
        false,
      );
    });
  });

  group('PhoneValidation.toE164 / tryParseE164', () {
    test('E164 roundtrip for CM', () {
      final cm = AfricanCountries.byCode('CM')!;
      final e164 = PhoneValidation.toE164(country: cm, nationalNumberRaw: '699123456');
      expect(e164, '+237699123456');
      final parsed = PhoneValidation.tryParseE164(e164);
      expect(parsed.country?.code, 'CM');
      expect(parsed.national, '699123456');
    });
  });
}

