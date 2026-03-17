part of 'package:edubus/main.dart';

class MqttConfig {
  final String host;
  final int port;
  final bool useWebSocket;
  final bool secure;
  final String username;
  final String password;
  final String clientId;
  final String chatTopic;
  final String parentTopic;
  MqttConfig({
    required this.host,
    required this.port,
    required this.useWebSocket,
    required this.secure,
    required this.username,
    required this.password,
    required this.clientId,
    required this.chatTopic,
    required this.parentTopic,
  });

  factory MqttConfig.fromJson(Map<String, dynamic> json) {
    return MqttConfig(
      host: (json['host'] ?? '').toString(),
      port: json['port'] is int ? json['port'] as int : int.tryParse('${json['port']}') ?? 1883,
      useWebSocket: json['useWebSocket'] == true,
      secure: json['secure'] == true,
      username: (json['username'] ?? '').toString(),
      password: (json['password'] ?? '').toString(),
      clientId: (json['clientId'] ?? '').toString(),
      chatTopic: (json['chatTopic'] ?? 'edubus/chat').toString(),
      parentTopic: (json['parentTopic'] ?? '').toString(),
    );
  }
}

class _ChatBus {
  final MqttService _mqtt = MqttService();

  final ValueNotifier<List<_ChatMessage>> messages = ValueNotifier<List<_ChatMessage>>(<_ChatMessage>[]);
  final ValueNotifier<bool> connecting = ValueNotifier<bool>(false);
  final ValueNotifier<String?> error = ValueNotifier<String?>(null);

  final Set<String> _seenMessageIds = <String>{};
  bool _historyLoaded = false;
  bool _started = false;

  late int _parentId;
  late String _parentEmail;
  late String _selfDisplayName;

  String get _historyKey {
    final safeEmail = _parentEmail
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    return 'chat_history_parent_${_parentId}_$safeEmail';
  }

  Future<void> start({
    required int parentId,
    required String parentEmail,
  }) async {
    _parentId = parentId;
    _parentEmail = parentEmail;
    _selfDisplayName = _displayNameFromEmail(parentEmail);

    if (!_historyLoaded) {
      await _loadPersistedMessages();
    }

    if (_started) return;
    _started = true;
    await _connectIfNeeded();
  }

  Future<void> stop() async {
    _started = false;
    if (_historyLoaded && messages.value.isNotEmpty) {
      await _persistMessages();
    }
    await _mqtt.disconnect();
  }

  Future<void> _connectIfNeeded() async {
    if (connecting.value) return;
    if (_mqtt.isConnected) return;

    connecting.value = true;
    error.value = null;

    final connectError = await _mqtt.connect(_onRawMessage);
    connecting.value = false;
    error.value = connectError;
  }

  void _onRawMessage(String raw) {
    final nowTs = DateTime.now().millisecondsSinceEpoch;
    var parsed = _ChatMessage.fromPayload(
      raw,
      selfEmail: _parentEmail,
      selfDisplayName: _selfDisplayName,
    );

    // Ensure timestamp exists even for legacy/non-JSON payloads.
    if (parsed.ts == null) {
      parsed = parsed.copyWith(ts: nowTs);
    }

    // Ensure id exists for dedupe.
    var id = parsed.id.trim();
    if (id.isEmpty) {
      id = 'legacy_${parsed.sender}_${parsed.ts}_${parsed.text.hashCode}';
      parsed = parsed.copyWith(id: id);
    }

    if (_seenMessageIds.contains(id)) return;
    _seenMessageIds.add(id);

    final next = <_ChatMessage>[parsed, ...messages.value];
    messages.value = next;
    _persistMessages();
  }

  String? send(
    String text, {
    required String selfEmail,
    required String selfDisplayName,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    if (!_mqtt.isConnected) return 'Not connected';

    final now = DateTime.now();
    final messageId = '${selfEmail}_${now.microsecondsSinceEpoch}';
    final tsMs = now.millisecondsSinceEpoch;
    final payload = jsonEncode({
      'id': messageId,
      'sender': selfDisplayName,
      'email': selfEmail,
      'text': trimmed,
      // Timestamp fields (for compatibility with different dashboards)
      'ts': tsMs, // milliseconds
      'tsSec': tsMs ~/ 1000, // seconds
      'sentAt': now.toIso8601String(),
    });

    final sendError = _mqtt.sendMessage(payload);
    if (sendError != null) {
      error.value = sendError;
      return sendError;
    }

    // Insert locally immediately; echo will be deduped by id.
    final msg = _ChatMessage(
      id: messageId,
      sender: selfDisplayName,
      email: selfEmail,
      text: trimmed,
      ts: tsMs,
    );
    if (!_seenMessageIds.contains(messageId)) {
      _seenMessageIds.add(messageId);
      messages.value = <_ChatMessage>[msg, ...messages.value];
      _persistMessages();
    }

    return null;
  }

  Future<void> _loadPersistedMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_historyKey);
      if (raw == null || raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final restored = <_ChatMessage>[];
      for (final item in decoded) {
        if (item is Map) {
          restored.add(_ChatMessage.fromJsonMap(item));
        }
      }
      messages.value = restored;
      for (final m in restored) {
        if (m.id.trim().isNotEmpty) _seenMessageIds.add(m.id.trim());
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Chat history load failed: $e');
      }
    } finally {
      _historyLoaded = true;
    }
  }

  Future<void> _persistMessages() async {
    if (!_historyLoaded) return;
    final list = messages.value;
    if (list.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final bounded = list.take(250).toList();
      final jsonList = bounded.map((m) => m.toJsonMap()).toList();
      await prefs.setString(_historyKey, jsonEncode(jsonList));
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Chat history persist failed: $e');
      }
    }
  }
}
