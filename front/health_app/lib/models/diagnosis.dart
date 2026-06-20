class Diagnosis {
  final String name;
  final String description;
  final String? icd10;

  const Diagnosis({
    required this.name,
    required this.description,
    this.icd10,
  });

  factory Diagnosis.fromJson(Map<String, dynamic> json) => Diagnosis(
        name: json['name'] as String,
        description: json['description'] as String,
        icd10: json['icd10'] as String?,
      );
}
