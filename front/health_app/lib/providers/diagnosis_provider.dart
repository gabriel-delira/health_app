import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/diagnosis.dart';
import '../models/sign.dart';
import '../services/diagnosis_service.dart';

// URL da Lambda — sobrescreva com --dart-define=API_BASE_URL=https://...
const _baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8080',
);

final diagnosisServiceProvider = Provider(
  (_) => DiagnosisService(baseUrl: _baseUrl),
);

final diagnosisProvider =
    AsyncNotifierProvider<DiagnosisNotifier, List<Diagnosis>>(
  DiagnosisNotifier.new,
);

class DiagnosisNotifier extends AsyncNotifier<List<Diagnosis>> {
  @override
  Future<List<Diagnosis>> build() async => [];

  Future<void> analyze(
    List<String> symptoms,
    List<Sign> signs, {
    String? location,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(diagnosisServiceProvider)
          .getDiagnoses(symptoms, signs, location: location),
    );
  }

  void reset() => state = const AsyncData([]);
}
