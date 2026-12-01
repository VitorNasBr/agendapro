import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/appointment.dart';
import '../../widgets/common.dart';

/// C4 – Agendamento confirmado (usa a resposta do POST /bookings).
class BookingSuccessPage extends StatelessWidget {
  const BookingSuccessPage({super.key, required this.appointment});

  final Appointment? appointment;

  @override
  Widget build(BuildContext context) {
    final a = appointment;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          children: [
            Center(
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppointmentStatus.concluido.color, width: 3),
                ),
                child: Icon(Icons.check, size: 48, color: AppointmentStatus.concluido.color),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Horário agendado!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'O profissional já vê seu horário na agenda dele.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.muted),
            ),
            const SizedBox(height: 24),
            if (a != null)
              Card(
                child: Column(
                  children: [
                    InfoRow('Local', a.businessName),
                    const Divider(),
                    InfoRow('Serviço', a.serviceName),
                    const Divider(),
                    InfoRow('Data', Fmt.weekdayDate(a.startsAt)),
                    const Divider(),
                    InfoRow('Horário', '${Fmt.time(a.startsAt)} – ${Fmt.time(a.endsAt)}'),
                    const Divider(),
                    InfoRow('Valor', '${Fmt.money(a.price)} (pagar no local)'),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            const Text(
              'Você pode cancelar até 2 horas antes, em Agendamentos.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.muted, fontSize: 13),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActions(
        children: [
          FilledButton(onPressed: () => context.go('/cli/agendamentos'), child: const Text('Ver meus agendamentos')),
          OutlinedButton(onPressed: () => context.go('/cli/inicio'), child: const Text('Voltar ao início')),
        ],
      ),
    );
  }
}
