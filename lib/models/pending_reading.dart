class PendingReading {
  const PendingReading({
    required this.clientUuid,
    required this.customerId,
    required this.readingDate,
    required this.readingValue,
    this.note,
    required this.ownerUserId,
    required this.savedAt,
  });

  final String clientUuid;
  final int customerId;
  final String readingDate;
  final double readingValue;
  final String? note;
  final int ownerUserId;
  final String savedAt;

  Map<String, dynamic> toDbMap() => {
        'client_uuid': clientUuid,
        'customer_id': customerId,
        'reading_date': readingDate,
        'reading_value': readingValue,
        'note': note,
        'owner_user_id': ownerUserId,
        'saved_at': savedAt,
      };

  factory PendingReading.fromDbMap(Map<String, dynamic> map) {
    return PendingReading(
      clientUuid: map['client_uuid'] as String,
      customerId: map['customer_id'] as int,
      readingDate: map['reading_date'] as String,
      readingValue: (map['reading_value'] as num).toDouble(),
      note: map['note'] as String?,
      ownerUserId: map['owner_user_id'] as int,
      savedAt: map['saved_at'] as String,
    );
  }

  Map<String, dynamic> toSyncJson() => {
        'client_uuid': clientUuid,
        'customer_id': customerId,
        'reading_date': readingDate,
        'reading_value': readingValue,
        if (note != null && note!.isNotEmpty) 'note': note,
      };

  PendingReading copyWith({
    String? clientUuid,
    int? customerId,
    String? readingDate,
    double? readingValue,
    String? note,
    int? ownerUserId,
    String? savedAt,
  }) {
    return PendingReading(
      clientUuid: clientUuid ?? this.clientUuid,
      customerId: customerId ?? this.customerId,
      readingDate: readingDate ?? this.readingDate,
      readingValue: readingValue ?? this.readingValue,
      note: note ?? this.note,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      savedAt: savedAt ?? this.savedAt,
    );
  }
}
