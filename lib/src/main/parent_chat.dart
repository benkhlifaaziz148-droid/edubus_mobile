part of 'package:edubus/main.dart';

class ParentChatScreen extends StatefulWidget {
  final int parentId;
  final String parentEmail;
  final String apiBaseUrl;
  const ParentChatScreen({
    super.key,
    required this.parentId,
    required this.parentEmail,
    required this.apiBaseUrl,
  });

  @override
  State<ParentChatScreen> createState() => _ParentChatScreenState();
}

class _ParentChatScreenState extends State<ParentChatScreen> {
  bool get connecting => _chatBus.connecting.value;
  String? get error => _chatBus.error.value;
  final TextEditingController messageController = TextEditingController();

  late final String _selfDisplayName = _displayNameFromEmail(widget.parentEmail);

  @override
  void initState() {
    super.initState();
    _chatBus.start(
      parentId: widget.parentId,
      parentEmail: widget.parentEmail,
    );
  }

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = messageController.text.trim();
    if (text.isEmpty) return;
    final sendError = _chatBus.send(
      text,
      selfEmail: widget.parentEmail,
      selfDisplayName: _selfDisplayName,
    );
    if (sendError != null) return;
    messageController.clear();
  }

  @override
  Widget build(BuildContext context) {
    const text2 = Color(0xFF94A3B8);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat parent'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (connecting) const Text('Connexion au broker...'),
            if (!connecting && error != null) Text(error!, style: const TextStyle(color: Colors.red)),
            if (!connecting && error == null)
              const Text('Messages en temps réel', style: TextStyle(color: text2)),
            const SizedBox(height: 12),
            Expanded(
              child: ValueListenableBuilder<List<_ChatMessage>>(
                valueListenable: _chatBus.messages,
                builder: (context, list, _) {
                  if (list.isEmpty) {
                    return const Center(child: Text('Aucun message pour le moment'));
                  }
                  return ListView.builder(
                    reverse: true,
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: _ChatMessageTile(message: list[index]),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: messageController,
                    decoration: const InputDecoration(
                      labelText: 'Votre message',
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: connecting ? null : _sendMessage,
                    child: const Text('Envoyer'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
