class ChatMessage {
  final String role;
  final String text;
  final bool isTemp;
  final Map<String, dynamic>? uiComponent;

  ChatMessage({
    required this.role,
    required this.text,
    this.isTemp = false,
    this.uiComponent,
  }) {
    // Validate that text is not empty unless it's a temporary message or has UI component
    if (!isTemp && text.trim().isEmpty && uiComponent == null) {
      throw ArgumentError('ChatMessage text cannot be empty unless it is temporary or has a UI component');
    }
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      role: json['role'] ?? 'ai',
      text: json['text'] ?? '',
      isTemp: json['isTemp'] ?? false,
      uiComponent: json['uiComponent'] ?? json['ui_component'], // Handle both formats for backward compatibility
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'role': role,
      'text': text,
      'isTemp': isTemp,
      'uiComponent': uiComponent, // Use consistent naming
    };
  }
}