import 'package:agendapro/core/formatters.dart';
import 'package:agendapro/models/working_hour.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  group('moeda', () {
    test('formata em reais com vírgula', () {
      expect(Fmt.money(45), r'R$ 45,00');
      expect(Fmt.money(55.5), r'R$ 55,50');
      expect(Fmt.money(1234.5), r'R$ 1.234,50');
      expect(Fmt.money(0), r'R$ 0,00');
    });

    test('formato curto sem centavos quando inteiro', () {
      expect(Fmt.moneyShort(35), r'R$ 35');
      expect(Fmt.moneyShort(35.9), r'R$ 35,90');
    });
  });

  group('datas', () {
    final d = DateTime(2026, 12, 1, 9, 5);

    test('hora e dia', () {
      expect(Fmt.time(d), '09:05');
      expect(Fmt.dayMonth(d), '01/12');
      expect(Fmt.date(d), '01/12/2026');
    });

    test('nomes em português', () {
      expect(Fmt.longDay(d), 'Terça, 1 de dezembro');
      expect(Fmt.weekdayDate(d), 'Terça, 01/12/2026');
      expect(Fmt.shortWeekdayDate(d), 'Ter, 01/12');
      expect(Fmt.monthYear(d), 'Dezembro 2026');
      expect(Fmt.weekdayShort(DateTime(2026, 12, 6)), 'Dom');
    });

    test('datas para a API', () {
      expect(Fmt.isoDate(d), '2026-12-01');
      expect(Fmt.isoMonth(d), '2026-12');
    });
  });

  group('outros', () {
    test('duração', () {
      expect(Fmt.duration(15), '15 min');
      expect(Fmt.duration(60), '1 h');
      expect(Fmt.duration(90), '1h30');
    });

    test('telefone, iniciais e WhatsApp', () {
      expect(Fmt.phone('11900000004'), '(11) 90000-0004');
      expect(Fmt.phone('1133334444'), '(11) 3333-4444');
      expect(Fmt.initials('Marcos Lima'), 'ML');
      expect(Fmt.initials('Barbearia do Vitor'), 'BV');
      expect(Fmt.whatsApp('(11) 90000-0004').toString(), 'https://wa.me/5511900000004');
    });

    test('máscara de telefone enquanto digita', () {
      final f = PhoneInputFormatter();
      final out = f.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '11900000004'));
      expect(out.text, '(11) 90000-0004');
    });

    test('resumo do horário de trabalho agrupa dias iguais', () {
      final hours = [
        const WorkingHour(weekday: 0),
        for (final d in [1, 2, 3, 4]) WorkingHour(weekday: d, startTime: '09:00', endTime: '18:00'),
        const WorkingHour(weekday: 5, startTime: '09:00', endTime: '20:00'),
        const WorkingHour(weekday: 6, startTime: '08:00', endTime: '14:00'),
      ];
      expect(summarizeWorkingHours(hours), 'Seg–Qui 09:00–18:00 · Sex 09:00–20:00 · Sáb 08:00–14:00');
    });
  });
}
