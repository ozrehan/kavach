import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One finished (or stopped/failed) agent task, stored locally.
class AgentHistoryEntry {
  final String goal;
  final String status; // done | stopped | failed | blocked | takeover
  final int steps;
  final String result;
  final DateTime at;
  const AgentHistoryEntry({
    required this.goal,
    required this.status,
    required this.steps,
    required this.result,
    required this.at,
  });

  Map<String, Object?> toJson() => {
    'goal': goal,
    'status': status,
    'steps': steps,
    'result': result,
    'at': at.toIso8601String(),
  };

  factory AgentHistoryEntry.fromJson(Map<String, dynamic> j) =>
      AgentHistoryEntry(
        goal: '${j['goal'] ?? ''}',
        status: '${j['status'] ?? 'done'}',
        steps: j['steps'] is int ? j['steps'] as int : 0,
        result: '${j['result'] ?? ''}',
        at: DateTime.tryParse('${j['at'] ?? ''}') ?? DateTime.now(),
      );
}

/// Local task history (shared_preferences), newest first, max 100.
class AgentHistory {
  static const _key = 'agent_history_v1';
  static const maxEntries = 100;

  Future<List<AgentHistoryEntry>> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key);
      if (raw == null || raw.isEmpty) return const [];
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return [
        for (final e in list)
          if (e is Map<String, dynamic>) AgentHistoryEntry.fromJson(e),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> add(AgentHistoryEntry entry) async {
    try {
      final entries = [entry, ...await load()].take(maxEntries).toList();
      final p = await SharedPreferences.getInstance();
      await p.setString(
        _key,
        jsonEncode([for (final e in entries) e.toJson()]),
      );
    } catch (_) {
      // History is best-effort; never break the agent loop.
    }
  }

  Future<void> clear() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove(_key);
    } catch (_) {}
  }
}

final agentHistory = AgentHistory();
