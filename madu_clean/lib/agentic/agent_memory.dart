import 'agent_api_client.dart';

class AgentMemoryEntry {
  const AgentMemoryEntry({
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final String role;
  final String content;
  final DateTime createdAt;

  factory AgentMemoryEntry.fromMap(Map<String, dynamic> map) {
    return AgentMemoryEntry(
      role: map['role']?.toString() ?? 'user',
      content: map['content']?.toString() ?? '',
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'role': role,
      'content': content,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class AgentMemory {
  AgentMemory({AgentApiClient? apiClient})
      : _apiClient =
            apiClient ?? AgentApiClient(timeout: const Duration(seconds: 3));

  final AgentApiClient _apiClient;
  final Map<String, Map<String, Object?>> _scopes =
      <String, Map<String, Object?>>{};

  Map<String, Object?> readScope(String scope) {
    final data = _scopes[scope];
    if (data == null) {
      return <String, Object?>{};
    }
    return Map<String, Object?>.from(data);
  }

  Object? read(String scope, String key) {
    return _scopes[scope]?[key];
  }

  void writeScope(String scope, Map<String, Object?> values) {
    _scopes[scope] = Map<String, Object?>.from(values);
  }

  void write(String scope, String key, Object? value) {
    final target = _scopes.putIfAbsent(scope, () => <String, Object?>{});
    target[key] = value;
  }

  Future<List<AgentMemoryEntry>> loadRecent({
    required String userId,
    required String memoryType,
    int limit = 10,
  }) async {
    try {
      final payload = await _apiClient.getPhp(
        '/agent_memory.php',
        queryParameters: <String, Object?>{
          'user_id': userId,
          'memory_type': memoryType,
          'limit': limit,
        },
      );
      final rows = _asList(payload['memory'] ?? payload['data']);
      final entries = rows.map(AgentMemoryEntry.fromMap).toList();
      write(
        'remote_memory:$memoryType',
        userId,
        entries.map((entry) => entry.toMap()).toList(),
      );
      return entries;
    } catch (_) {
      final cached = read('remote_memory:$memoryType', userId);
      if (cached is Iterable) {
        return cached
            .whereType<Map>()
            .map((item) => AgentMemoryEntry.fromMap(
                  item.map((key, value) => MapEntry(key.toString(), value)),
                ))
            .toList();
      }
      return const <AgentMemoryEntry>[];
    }
  }

  Future<void> rememberTurn({
    required String userId,
    required String memoryType,
    required String role,
    required String content,
  }) async {
    final entry = AgentMemoryEntry(
      role: role,
      content: content,
      createdAt: DateTime.now(),
    );
    write('last_memory_turn:$memoryType', userId, entry.toMap());
    try {
      await _apiClient.postPhp('/agent_memory.php', <String, Object?>{
        'user_id': userId,
        'memory_type': memoryType,
        'role': role,
        'content': content,
      });
    } catch (_) {
      final pending = read('pending_memory:$memoryType', userId);
      final turns = pending is List ? List<Object?>.from(pending) : <Object?>[];
      turns.add(entry.toMap());
      write('pending_memory:$memoryType', userId, turns);
    }
  }

  Future<void> clearRemote({
    required String userId,
    required String memoryType,
  }) async {
    write('remote_memory:$memoryType', userId, const <Object?>[]);
    write('pending_memory:$memoryType', userId, const <Object?>[]);
    try {
      await _apiClient.deletePhp('/agent_memory.php', <String, Object?>{
        'user_id': userId,
        'memory_type': memoryType,
      });
    } catch (_) {}
  }

  List<Map<String, dynamic>> _asList(Object? value) {
    if (value is Iterable) {
      return value
          .whereType<Map>()
          .map((item) => item.map((key, val) => MapEntry(key.toString(), val)))
          .toList();
    }
    return const <Map<String, dynamic>>[];
  }
}
