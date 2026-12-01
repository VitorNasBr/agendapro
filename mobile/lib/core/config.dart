/// URL base da API. Troque com `--dart-define=API_URL=http://...`.
/// O padrão `10.0.2.2` é o endereço do computador visto pelo emulador Android.
const String apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:3333');
