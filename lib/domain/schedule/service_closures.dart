import 'dart:convert';

class ServiceClosure {
  const ServiceClosure({
    required this.date,
    required this.nameFa,
    required this.nameEn,
    this.jalali = '',
    this.sourceFa = '',
    this.sourceEn = '',
  });

  final DateTime date;
  final String nameFa;
  final String nameEn;
  final String jalali;
  final String sourceFa;
  final String sourceEn;

  String name({required bool persian}) => persian ? nameFa : nameEn;
}

class ServiceClosures {
  ServiceClosures(Iterable<ServiceClosure> closures)
    : _byDate = {for (final c in closures) _key(c.date): c};

  const ServiceClosures.none() : _byDate = const {};

  factory ServiceClosures.fromJson(String json) {
    final root = jsonDecode(json) as Map<String, dynamic>;
    final list = root['closures'] as List<dynamic>? ?? const [];
    return ServiceClosures([
      for (final c in list.cast<Map<String, dynamic>>())
        if (c['kind'] == null || c['kind'] == 'full')
          ServiceClosure(
            date: DateTime.parse(c['date'] as String),
            jalali: c['jalali'] as String? ?? '',
            nameFa: c['nameFa'] as String? ?? '',
            nameEn: c['nameEn'] as String? ?? '',
            sourceFa: c['sourceFa'] as String? ?? '',
            sourceEn: c['sourceEn'] as String? ?? '',
          ),
    ]);
  }

  final Map<int, ServiceClosure> _byDate;

  static int _key(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  Iterable<ServiceClosure> get closures => _byDate.values;

  ServiceClosure? closureOn(DateTime day) => _byDate[_key(day)];

  bool isClosed(DateTime day) => _byDate.containsKey(_key(day));

  ServiceClosure? nextClosure(DateTime from, {int days = 370}) {
    var day = DateTime(from.year, from.month, from.day);
    for (var i = 0; i < days; i++) {
      final c = closureOn(day);
      if (c != null) return c;
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return null;
  }
}
