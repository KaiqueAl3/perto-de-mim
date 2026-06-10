enum ChatRole { user, assistant }

class ChatMessage {
  final ChatRole role;
  final String text;
  final DateTime time;
  final bool isError;

  ChatMessage({
    required this.role,
    required this.text,
    DateTime? time,
    this.isError = false,
  }) : time = time ?? DateTime.now();

  bool get isUser => role == ChatRole.user;

  Map<String, String> toApiMessage() => {
        'role': isUser ? 'user' : 'assistant',
        'content': text,
      };
}
