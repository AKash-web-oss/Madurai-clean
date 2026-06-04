import 'dart:collection';

class AgentLogEntry {
  const AgentLogEntry({
    required this.time,
    required this.level,
    required this.message,
    this.metadata = const <String, Object?>{},
  });

  final DateTime time;
  final String level;
  final String message;
  final Map<String, Object?> metadata;
}

class AgentLogger {
  AgentLogger({this.maxEntries = 300});

  final int maxEntries;
  final ListQueue<AgentLogEntry> _entries = ListQueue<AgentLogEntry>();

  List<AgentLogEntry> get entries => List<AgentLogEntry>.unmodifiable(_entries);

  void info(String message, {Map<String, Object?> metadata = const {}}) {
    _push('info', message, metadata);
  }

  void warn(String message, {Map<String, Object?> metadata = const {}}) {
    _push('warn', message, metadata);
  }

  void error(String message, {Map<String, Object?> metadata = const {}}) {
    _push('error', message, metadata);
  }

  void _push(String level, String message, Map<String, Object?> metadata) {
    _entries.addLast(
      AgentLogEntry(
        time: DateTime.now(),
        level: level,
        message: message,
        metadata: metadata,
      ),
    );
    while (_entries.length > maxEntries) {
      _entries.removeFirst();
    }
  }
}
