import 'package:dio/dio.dart';
import '../models/diagnosis.dart';
import '../models/sign.dart';

class DiagnosisService {
  final Dio _dio;
  final String baseUrl;

  DiagnosisService({required this.baseUrl}) : _dio = Dio();

  Future<List<Diagnosis>> getDiagnoses(
    List<String> symptoms,
    List<Sign> signs, {
    String? location,
  }) async {
    final body = <String, dynamic>{
      'symptoms': symptoms,
      'signs': signs.map((s) => s.toJson()).toList(),
    };
    if (location != null && location.isNotEmpty) {
      body['location'] = location;
    }
    final response = await _dio.post(
      '$baseUrl/diagnosis',
      data: body,
    );
    final data = response.data as Map<String, dynamic>;
    final list = data['diagnoses'] as List;
    return list
        .map((d) => Diagnosis.fromJson(d as Map<String, dynamic>))
        .toList();
  }
}
