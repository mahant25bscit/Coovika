class CookingStep {
  const CookingStep({
    required this.number,
    required this.instruction,
    this.durationMinutes,
  });

  final int number;
  final String instruction;
  final int? durationMinutes;

  Map<String, Object?> toJson() => <String, Object?>{
    'number': number,
    'instruction': instruction,
    'durationMinutes': durationMinutes,
  };

  factory CookingStep.fromJson(Map<String, Object?> json) {
    final Object? number = json['number'];
    final Object? instruction = json['instruction'];
    final Object? durationMinutes = json['durationMinutes'];
    if (number is! int || instruction is! String) {
      throw const FormatException(
        'Cooking step number and instruction are required.',
      );
    }
    if (durationMinutes != null && durationMinutes is! int) {
      throw const FormatException('Cooking step duration must be an integer.');
    }
    return CookingStep(
      number: number,
      instruction: instruction,
      durationMinutes: durationMinutes is int ? durationMinutes : null,
    );
  }
}
