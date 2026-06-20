class Sign {
  final String name;
  final String value;

  const Sign({required this.name, required this.value});

  Map<String, dynamic> toJson() => {'name': name, 'value': value};
}
