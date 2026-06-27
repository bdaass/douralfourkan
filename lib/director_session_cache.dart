import 'static_classes.dart';

enum DirectorSyncMode { full, light, recapOnly }

/// In-memory director dashboard cache for the current app session.
class DirectorSessionCache {
  static final Map<String, Director> _store = {};

  static Director? read(String directorName) {
    final director = _store[directorName];
    if (director == null) return null;
    return Director(
      directorInfo: Map<String, dynamic>.from(director.directorInfo),
      supervisorsList: List<Supervisor>.from(director.supervisorsList),
    );
  }

  static void write(String directorName, Director director) {
    _store[directorName] = Director(
      directorInfo: Map<String, dynamic>.from(director.directorInfo),
      supervisorsList: List<Supervisor>.from(director.supervisorsList),
    );
  }

  static void clearAll() => _store.clear();
}
