// lib/models/api_response.dart
class AiResponse {
  final String answer;
  final Map<String, dynamic>? uiComponent; // You could even make a class for this!

  AiResponse({required this.answer, this.uiComponent});

  factory AiResponse.fromJson(Map<String, dynamic> json) {
    return AiResponse(
      answer: json['answer'] ?? json['data']?['llm_response'] ?? 'Sorry, I received an unknown response.',
      uiComponent: json['ui_component'] ?? json['data']?['ui_component'],
    );
  }
}