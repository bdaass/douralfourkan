import 'static_classes.dart';

enum SupervisorSyncMode { full, light, recapOnly }

/// In-memory supervisor dashboard cache for the current app session.
class SupervisorSessionCache {
  static final Map<String, Map<String, dynamic>> _store = {};

  static String _key(String branch, String supervisorName) =>
      '$branch::$supervisorName';

  static Map<String, dynamic>? read(String branch, String supervisorName) {
    final data = _store[_key(branch, supervisorName)];
    if (data == null) return null;
    return _cloneEntry(data);
  }

  static void write(
    String branch,
    String supervisorName,
    Map<String, dynamic> data,
  ) {
    _store[_key(branch, supervisorName)] = _cloneEntry(data);
  }

  static void clearAll() => _store.clear();

  static Map<String, dynamic> _cloneEntry(Map<String, dynamic> data) {
    final teachers = data['teachersList'] as List<Teacher>? ?? [];
    return {
      'supervisorInfo': Map<String, dynamic>.from(data['supervisorInfo'] ?? {}),
      'teachersList': List<Teacher>.from(teachers),
    };
  }
}

/// Runs async work in small parallel chunks to avoid Firestore overload.
Future<List<T>> mapConcurrent<T, R>(
  Iterable<R> items,
  Future<T> Function(R item) action, {
  int concurrency = 6,
}) async {
  final list = items.toList();
  if (list.isEmpty) return [];
  final results = <T>[];
  for (var i = 0; i < list.length; i += concurrency) {
    final chunk = list.skip(i).take(concurrency);
    results.addAll(await Future.wait(chunk.map(action)));
  }
  return results;
}

const int supervisorFetchConcurrency = 6;
const int recapFetchConcurrency = 20;
const int directorFetchConcurrency = 8;
