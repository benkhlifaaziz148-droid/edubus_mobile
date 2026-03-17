part of 'package:edubus/main.dart';

class _ChatMessage {
  final String id;
  final String sender;
  final String? email;
  final String text;
  final int? ts;

  const _ChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    this.email,
    this.ts,
  });

  _ChatMessage copyWith({
    String? id,
    String? sender,
    String? email,
    String? text,
    int? ts,
  }) {
    return _ChatMessage(
      id: id ?? this.id,
      sender: sender ?? this.sender,
      email: email ?? this.email,
      text: text ?? this.text,
      ts: ts ?? this.ts,
    );
  }

  bool get isAdmin => sender.trim().toLowerCase() == 'admin';

  String get initial {
    final s = sender.trim();
    if (s.isEmpty) return '?';
    return s.characters.first.toUpperCase();
  }

  static _ChatMessage fromPayload(
    String raw, {
    required String selfEmail,
    required String selfDisplayName,
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const _ChatMessage(id: '', sender: '', text: '');
    }

    // Preferred format: JSON { sender, email, text }
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          final id = (decoded['id'] ?? '').toString().trim();
          final sender = (decoded['sender'] ?? decoded['username'] ?? '').toString().trim();
          final email = (decoded['email'] ?? '').toString().trim();
          final text = (decoded['text'] ?? decoded['message'] ?? '').toString();
          int? ts = decoded['ts'] is int
              ? decoded['ts'] as int
              : int.tryParse((decoded['ts'] ?? '').toString());

          // Fallbacks: tsSec (seconds) or sentAt (ISO 8601)
          if (ts == null) {
            final tsSec = decoded['tsSec'] is int
                ? decoded['tsSec'] as int
                : int.tryParse((decoded['tsSec'] ?? '').toString());
            if (tsSec != null) {
              ts = tsSec * 1000;
            }
          }
          if (ts == null) {
            final sentAt = (decoded['sentAt'] ?? decoded['createdAt'] ?? '').toString().trim();
            if (sentAt.isNotEmpty) {
              final parsed = DateTime.tryParse(sentAt);
              if (parsed != null) {
                ts = parsed.millisecondsSinceEpoch;
              }
            }
          }
          if (text.trim().isNotEmpty) {
            final resolvedSender = _resolveSelfName(sender, email, selfEmail, selfDisplayName);
            return _ChatMessage(
              id: id,
              sender: resolvedSender,
              email: email.isEmpty ? null : email,
              text: text,
              ts: ts,
            );
          }
        }
      } catch (_) {
        // Fallback to legacy parsing below.
      }
    }

    final legacy = _parseLegacyChat(trimmed);
    final resolvedSender = _resolveSelfName(legacy.sender, legacy.email, selfEmail, selfDisplayName);
    return _ChatMessage(
      id: '',
      sender: resolvedSender,
      email: legacy.email,
      text: legacy.text,
      ts: null,
    );
  }

  Map<String, dynamic> toJsonMap() {
    return {
      'id': id,
      'sender': sender,
      'email': email,
      'text': text,
      'ts': ts,
    };
  }

  factory _ChatMessage.fromJsonMap(Map data) {
    final id = (data['id'] ?? '').toString();
    final sender = (data['sender'] ?? '').toString();
    final email = (data['email'] ?? '').toString();
    final text = (data['text'] ?? '').toString();
    final ts = data['ts'] is int ? data['ts'] as int : int.tryParse((data['ts'] ?? '').toString());
    return _ChatMessage(
      id: id,
      sender: sender,
      email: email.isEmpty ? null : email,
      text: text,
      ts: ts,
    );
  }

  static String _resolveSelfName(
    String sender,
    String? senderEmail,
    String selfEmail,
    String selfDisplayName,
  ) {
    final s = sender.trim();
    if (s.toLowerCase() == 'moi') return selfDisplayName;
    if ((senderEmail ?? '').trim().isNotEmpty && senderEmail!.trim().toLowerCase() == selfEmail.trim().toLowerCase()) {
      return selfDisplayName;
    }
    return s;
  }
}

class _LegacyParsedChat {
  final String sender;
  final String? email;
  final String text;

  const _LegacyParsedChat({
    required this.sender,
    required this.text,
    required this.email,
  });
}

_LegacyParsedChat _parseLegacyChat(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return const _LegacyParsedChat(sender: '', text: '', email: null);

  // Format: [Username] message
  if (trimmed.startsWith('[')) {
    final endBracket = trimmed.indexOf(']');
    if (endBracket > 1) {
      final sender = trimmed.substring(1, endBracket).trim();
      var text = trimmed.substring(endBracket + 1).trimLeft();
      if (text.startsWith(':')) text = text.substring(1).trimLeft();
      return _LegacyParsedChat(sender: sender, text: text, email: null);
    }
  }

  // Fallback: Username: message
  final colonIndex = trimmed.indexOf(':');
  if (colonIndex > 0 && colonIndex < 48) {
    final sender = trimmed.substring(0, colonIndex).trim();
    final text = trimmed.substring(colonIndex + 1).trimLeft();
    if (sender.isNotEmpty && text.isNotEmpty) {
      return _LegacyParsedChat(sender: sender, text: text, email: null);
    }
  }

  return _LegacyParsedChat(sender: '', text: trimmed, email: null);
}

String _displayNameFromEmail(String email) {
  final trimmed = email.trim();
  if (!trimmed.contains('@')) return trimmed.isEmpty ? 'Utilisateur' : trimmed;
  final local = trimmed.split('@').first;
  final cleaned = local.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), ' ').trim();
  if (cleaned.isEmpty) return 'Utilisateur';
  final parts = cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return 'Utilisateur';

  String cap(String s) {
    if (s.isEmpty) return s;
    final first = s.substring(0, 1).toUpperCase();
    final rest = s.length > 1 ? s.substring(1).toLowerCase() : '';
    return '$first$rest';
  }

  return parts.take(2).map(cap).join(' ');
}

class _ChatMessageTile extends StatelessWidget {
  final _ChatMessage message;
  const _ChatMessageTile({required this.message});

  String _timeLabel() {
    final ts = message.ts;
    if (ts == null) return "À l'instant";
    final when = DateTime.fromMillisecondsSinceEpoch(ts);
    final diff = DateTime.now().difference(when);
    if (diff.inSeconds < 60) return "À l'instant";
    final hh = when.hour.toString().padLeft(2, '0');
    final mm = when.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    const text2 = Color(0xFF94A3B8);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final showAvatar = !message.isAdmin;

    final senderLabel = message.sender.trim().isEmpty ? 'Utilisateur' : message.sender.trim();

    final bubbleColor = message.isAdmin
        ? cs.primary
        : (theme.inputDecorationTheme.fillColor ?? cs.surface);

    final bubbleTextColor = message.isAdmin ? Colors.white : cs.onSurface;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showAvatar) ...[
          CircleAvatar(
            radius: 18,
            backgroundColor: cs.error,
            child: Text(
              message.initial,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    senderLabel,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    _timeLabel(),
                    style: const TextStyle(
                      fontSize: 12,
                      color: text2,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, constraints) {
                  final maxWidth = constraints.maxWidth * 0.85;
                  return ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: Container(
                      width: message.isAdmin ? double.infinity : null,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: bubbleColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        message.text,
                        style: TextStyle(
                          color: bubbleTextColor,
                          fontSize: 18,
                          height: 1.25,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
