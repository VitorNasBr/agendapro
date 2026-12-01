# AgendaPro – app Flutter

App mobile do AgendaPro. Veja o [README principal](../README.md) para o projeto completo.

```bash
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:3333
flutter analyze
flutter test
```

Estrutura de `lib/`:

- `core/` – cliente HTTP, sessão, rotas (redirect por perfil), tema e formatadores pt-BR
- `models/` – modelos lidos da API
- `services/` – chamadas à API (profissional e cliente)
- `providers/` – estado com Riverpod
- `features/auth`, `features/professional`, `features/client` – telas
- `widgets/` – componentes compartilhados (faixa da semana, grade de horários, estados de carregando/erro/vazio)
