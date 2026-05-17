import 'package:uuid/uuid.dart';

const _uuid = Uuid();

final _uuidRegex = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  caseSensitive: false,
);

bool isValidUuid(String? value) {
  return _uuidRegex.hasMatch('${value ?? ''}');
}

String newUuid() => _uuid.v4();

String ensureValidUuid(String? value) {
  return isValidUuid(value) ? value! : newUuid();
}
