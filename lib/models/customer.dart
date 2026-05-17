class Customer {
  const Customer({
    required this.id,
    required this.name,
    this.phone,
    required this.initialReading,
    required this.lastReading,
  });

  final int id;
  final String name;
  final String? phone;
  final double initialReading;
  final double lastReading;

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: json['id'] as int,
      name: json['name'] as String,
      phone: json['phone'] as String?,
      initialReading: _toDouble(json['initial_reading']),
      lastReading: _toDouble(json['last_reading']),
    );
  }

  Map<String, dynamic> toDbMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'initial_reading': initialReading,
        'last_reading': lastReading,
      };

  factory Customer.fromDbMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'] as int,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      initialReading: _toDouble(map['initial_reading']),
      lastReading: _toDouble(map['last_reading']),
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? 0;
  }

  String get displayLabel => '#$id - $name (آخر: $lastReading)';
}
