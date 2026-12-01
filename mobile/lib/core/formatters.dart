import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Formatação em pt-BR. Chame `initializeDateFormatting('pt_BR')` antes de usar as datas.
class Fmt {
  Fmt._();

  static final _money = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$', decimalDigits: 2);

  /// 45 → "R$ 45,00"
  static String money(num value) => _money.format(value).replaceAll(' ', ' ');

  /// "R$ 45" (sem centavos quando inteiro), usado em listas compactas.
  static String moneyShort(num value) =>
      value == value.roundToDouble() ? 'R\$ ${value.toInt()}' : money(value);

  /// 09:30
  static String time(DateTime d) => DateFormat('HH:mm', 'pt_BR').format(d.toLocal());

  /// 01/12
  static String dayMonth(DateTime d) => DateFormat('dd/MM', 'pt_BR').format(d.toLocal());

  /// 01/12/2026
  static String date(DateTime d) => DateFormat('dd/MM/yyyy', 'pt_BR').format(d.toLocal());

  /// Terça, 01/12/2026
  static String weekdayDate(DateTime d) => '${weekdayNames[d.toLocal().weekday % 7]}, ${date(d)}';

  /// Terça, 1 de dezembro
  static String longDay(DateTime d) =>
      '${weekdayNames[d.toLocal().weekday % 7]}, ${DateFormat("d 'de' MMMM", 'pt_BR').format(d.toLocal())}';

  /// Ter, 01/12
  static String shortWeekdayDate(DateTime d) =>
      capitalize('${weekdayShort(d.toLocal())}, ${dayMonth(d)}');

  /// Dezembro 2026
  static String monthYear(DateTime d) => capitalize(DateFormat('MMMM yyyy', 'pt_BR').format(d));

  /// 2026-12-01 (data usada nas consultas à API)
  static String isoDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  /// 2026-12
  static String isoMonth(DateTime d) => DateFormat('yyyy-MM').format(d);

  static const _weekdaysShort = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];
  static const weekdayNames = ['Domingo', 'Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado'];

  /// Seg, Ter...
  static String weekdayShort(DateTime d) => _weekdaysShort[d.weekday % 7];

  /// Nome do dia pelo índice da API (0 = domingo).
  static String weekdayShortByIndex(int weekday) => _weekdaysShort[weekday];

  /// 45 → "45 min", 60 → "1 h", 90 → "1h30"
  static String duration(int minutes) {
    if (minutes < 60) return '$minutes min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '$h h' : '${h}h${m.toString().padLeft(2, '0')}';
  }

  /// "11900000004" → "(11) 90000-0004"
  static String phone(String raw) {
    final d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.length == 11) return '(${d.substring(0, 2)}) ${d.substring(2, 7)}-${d.substring(7)}';
    if (d.length == 10) return '(${d.substring(0, 2)}) ${d.substring(2, 6)}-${d.substring(6)}';
    return raw;
  }

  static String digits(String raw) => raw.replaceAll(RegExp(r'\D'), '');

  /// "Marcos Lima" → "ML"
  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  static String capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  /// Link do WhatsApp: `https://wa.me/55<telefone>`
  static Uri whatsApp(String phone) {
    final d = digits(phone);
    return Uri.parse('https://wa.me/${d.startsWith('55') && d.length > 11 ? d : '55$d'}');
  }
}

/// Máscara de telefone enquanto digita: (11) 90000-0000
class PhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var d = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (d.length > 11) d = d.substring(0, 11);
    final b = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i == 0) b.write('(');
      if (i == 2) b.write(') ');
      if (d.length == 11 ? i == 7 : i == 6) b.write('-');
      b.write(d[i]);
    }
    final text = b.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
