import 'package:field_meter_reader/utils/uuid_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('isValidUuid accepts v4 uuid', () {
    expect(
      isValidUuid('550e8400-e29b-41d4-a716-446655440000'),
      isTrue,
    );
  });

  test('isValidUuid rejects invalid strings', () {
    expect(isValidUuid('not-a-uuid'), isFalse);
    expect(isValidUuid(null), isFalse);
  });

  test('ensureValidUuid keeps valid uuid', () {
    const value = '550e8400-e29b-41d4-a716-446655440000';
    expect(ensureValidUuid(value), value);
  });

  test('ensureValidUuid generates new uuid for invalid', () {
    final value = ensureValidUuid('legacy-id');
    expect(isValidUuid(value), isTrue);
  });
}
