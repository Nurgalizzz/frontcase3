import 'dart:convert';
import 'dart:math';

import '../format.dart';

/// Черновик поездки, который заполняется по шагам мастера.
class TravelerDraft {
  TravelerDraft({this.firstName = '', this.lastName = ''});
  String firstName;
  String lastName;

  bool get isValid => firstName.trim().isNotEmpty && lastName.trim().isNotEmpty;
  String get fullName => '${firstName.trim()} ${lastName.trim()}'.trim();
}

class OrderDraft {
  OrderDraft() {
    final start = Fmt.today().add(const Duration(days: 16));
    date = start;
    checkIn = start;
    checkOut = start.add(const Duration(days: 3));
    transferDate = start;
  }

  String from = 'Омск';
  String to = 'Москва';
  late DateTime date;
  List<TravelerDraft> travelers = [TravelerDraft(firstName: 'Иван', lastName: 'Иванов')];

  String? hotelCity;
  late DateTime checkIn;
  late DateTime checkOut;

  String plan = 'BASIC';
  DateTime? insuranceFrom;
  DateTime? insuranceTo;

  String pickup = 'Шереметьево, терминал B';
  String dropoff = 'Москва, Тверская, 10';
  late DateTime transferDate;
  int transferHour = 15;
  int transferMinute = 30;

  String get city => hotelCity ?? to;

  // Ключ идемпотентности: один на попытку оформления. Пока тело не меняется,
  // повтор после обрыва сети идёт с тем же ключом, и дубль не создаётся.
  String? _key;
  String? _keyBody;

  String idempotencyKeyFor(Map<String, dynamic> body) {
    final encoded = jsonEncode(body);
    if (_key == null || _keyBody != encoded) {
      _key = _uuid();
      _keyBody = encoded;
    }
    return _key!;
  }

  /// Проверки те же, что у OrderRequest на бэкенде.
  String? validate() {
    if (from.trim().isEmpty || to.trim().isEmpty) return 'Укажите, откуда и куда летите';
    if (travelers.isEmpty || travelers.any((t) => !t.isValid)) return 'Укажите имя и фамилию каждого путешественника';
    if (city.trim().isEmpty) return 'Укажите город проживания';
    if (!checkOut.isAfter(checkIn)) return 'Выезд должен быть позже заезда';
    if (!checkOut.isAfter(date)) return 'Выезд из гостиницы должен быть позже даты вылета';
    if (pickup.trim().isEmpty || dropoff.trim().isEmpty) return 'Заполните адреса трансфера';
    return null;
  }

  Map<String, dynamic> toJson() {
    final transfer = DateTime(transferDate.year, transferDate.month, transferDate.day, transferHour, transferMinute);
    return {
      'from': from.trim(),
      'to': to.trim(),
      'date': _day(date),
      'travelers': [
        for (final t in travelers) {'firstName': t.firstName.trim(), 'lastName': t.lastName.trim()}
      ],
      'hotel': {'city': city.trim(), 'checkIn': _day(checkIn), 'checkOut': _day(checkOut)},
      'insurance': {
        'plan': plan,
        if (insuranceFrom != null && insuranceTo != null) ...{
          'from': _day(insuranceFrom!),
          'to': _day(insuranceTo!),
        },
      },
      'transfer': {
        'pickup': pickup.trim(),
        'dropoff': dropoff.trim(),
        'time': '${_day(transfer)}T${_two(transfer.hour)}:${_two(transfer.minute)}:00',
      },
    };
  }

  /// Черновик из существующего заказа — для «Изменить поездку».
  factory OrderDraft.fromPayload(Map<String, dynamic> p) {
    final d = OrderDraft();
    d.from = p['from'] as String? ?? d.from;
    d.to = p['to'] as String? ?? d.to;
    d.date = DateTime.tryParse(p['date'] as String? ?? '') ?? d.date;
    final travelers = (p['travelers'] as List?) ?? const [];
    if (travelers.isNotEmpty) {
      d.travelers = [
        for (final t in travelers.cast<Map>())
          TravelerDraft(firstName: t['firstName'] as String? ?? '', lastName: t['lastName'] as String? ?? ''),
      ];
    }
    final hotel = (p['hotel'] as Map?) ?? const {};
    d.hotelCity = hotel['city'] as String?;
    d.checkIn = DateTime.tryParse(hotel['checkIn'] as String? ?? '') ?? d.checkIn;
    d.checkOut = DateTime.tryParse(hotel['checkOut'] as String? ?? '') ?? d.checkOut;
    final ins = (p['insurance'] as Map?) ?? const {};
    d.plan = ins['plan'] as String? ?? d.plan;
    d.insuranceFrom = DateTime.tryParse(ins['from'] as String? ?? '');
    d.insuranceTo = DateTime.tryParse(ins['to'] as String? ?? '');
    final tr = (p['transfer'] as Map?) ?? const {};
    d.pickup = tr['pickup'] as String? ?? d.pickup;
    d.dropoff = tr['dropoff'] as String? ?? d.dropoff;
    final time = DateTime.tryParse(tr['time'] as String? ?? '');
    if (time != null) {
      d.transferDate = DateTime(time.year, time.month, time.day);
      d.transferHour = time.hour;
      d.transferMinute = time.minute;
    }
    return d;
  }

  static String _two(int v) => v.toString().padLeft(2, '0');
  static String _day(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

  static String _uuid() {
    final r = Random.secure();
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((e) => e.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }
}

