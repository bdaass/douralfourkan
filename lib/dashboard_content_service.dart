import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:shared_preferences/shared_preferences.dart';

import 'common_functions.dart';
import 'news_image_service.dart';

class HuffazEntry {
  final String? id;
  final String name;
  final String year;
  final String branch;
  final String teacher;
  final bool hasIjaza;
  final String ijazaNote;

  const HuffazEntry({
    this.id,
    required this.name,
    required this.year,
    required this.branch,
    this.teacher = '',
    this.hasIjaza = false,
    this.ijazaNote = '',
  });

  factory HuffazEntry.fromMap(Map<String, dynamic> data, {String? id}) {
    final hasIjaza = data['hasIjaza'] == true ||
        data['hasIjaza']?.toString().toLowerCase() == 'true';
    return HuffazEntry(
      id: id,
      name: data['name']?.toString() ?? '',
      year: data['year']?.toString() ?? '',
      branch: data['branch']?.toString() ?? '',
      teacher: data['teacher']?.toString() ?? '',
      hasIjaza: hasIjaza,
      ijazaNote: data['ijazaNote']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'year': year,
        'branch': branch,
        'teacher': teacher,
        'hasIjaza': hasIjaza,
        'ijazaNote': ijazaNote,
      };
}

class NewsItem {
  final String? id;
  final String title;
  final String body;
  final String date;
  final String? imageUrl;
  final String? imageStoragePath;

  const NewsItem({
    this.id,
    required this.title,
    required this.body,
    required this.date,
    this.imageUrl,
    this.imageStoragePath,
  });

  factory NewsItem.fromMap(Map<String, dynamic> data, {String? id}) {
    return NewsItem(
      id: id,
      title: data['title']?.toString() ?? '',
      body: data['body']?.toString() ?? '',
      date: data['date']?.toString() ?? '',
      imageUrl: _readImageUrl(data),
      imageStoragePath: _readStoragePath(data),
    );
  }

  static String? _readImageUrl(Map<String, dynamic> data) {
    final direct = data['imageUrl']?.toString();
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    final list = data['imageUrls'];
    if (list is List && list.isNotEmpty) {
      final first = list.first?.toString().trim();
      if (first != null && first.isNotEmpty) return first;
    }
    return null;
  }

  static String? _readStoragePath(Map<String, dynamic> data) {
    final direct = data['imageStoragePath']?.toString();
    if (direct != null && direct.trim().isNotEmpty) return direct.trim();
    final list = data['imageStoragePaths'];
    if (list is List && list.isNotEmpty) {
      final first = list.first?.toString().trim();
      if (first != null && first.isNotEmpty) return first;
    }
    return null;
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'body': body,
        'date': date,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (imageStoragePath != null) 'imageStoragePath': imageStoragePath,
      };
}

class BranchProfile {
  final String name;
  final String location;
  final String phone;
  final String email;
  final String imageAsset;
  final String? imageUrl;
  final String? storageKey;
  final String? description;
  final String? mapsUrl;
  final int? cachedStudentCount;
  final int? cachedTeacherCount;

  const BranchProfile({
    required this.name,
    required this.location,
    required this.phone,
    required this.email,
    this.imageAsset = 'assets/branches_list.jpg',
    this.imageUrl,
    this.storageKey,
    this.description,
    this.mapsUrl,
    this.cachedStudentCount,
    this.cachedTeacherCount,
  });

  factory BranchProfile.fromMap(String name, Map<String, dynamic> data) {
    return BranchProfile(
      name: name,
      location: data['location']?.toString() ?? 'عكار — لبنان',
      phone: data['phone']?.toString() ?? defaultAboutInfo.phone,
      email: data['email']?.toString() ?? defaultAboutInfo.email,
      imageAsset: data['imageAsset']?.toString() ?? 'assets/branches_list.jpg',
      imageUrl: data['imageUrl']?.toString(),
      storageKey: data['storageKey']?.toString(),
      description: data['description']?.toString(),
      mapsUrl: _mapsUrlFromData(data),
      cachedStudentCount: _asInt(data['cachedStudentCount']),
      cachedTeacherCount: _asInt(data['cachedTeacherCount']),
    );
  }

  factory BranchProfile.fallback(String name) {
    return BranchProfile(
      name: name,
      location: 'عكار — لبنان',
      phone: defaultAboutInfo.phone,
      email: defaultAboutInfo.email,
      storageKey: DashboardContentService.branchStorageKey(name),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'location': location,
        'phone': phone,
        'email': email,
        'imageAsset': imageAsset,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (storageKey != null) 'storageKey': storageKey,
        if (description != null) 'description': description,
        if (mapsUrl != null) 'mapsUrl': mapsUrl,
        if (cachedStudentCount != null) 'cachedStudentCount': cachedStudentCount,
        if (cachedTeacherCount != null) 'cachedTeacherCount': cachedTeacherCount,
      };

  Uri get mapsUri {
    final link = mapsUrl?.trim();
    if (link != null && link.isNotEmpty) {
      final uri = Uri.tryParse(link);
      if (uri != null && uri.hasScheme) return uri;
      return Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(link)}',
      );
    }
    return Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(location)}',
    );
  }

  static String? _mapsUrlFromData(Map<String, dynamic> data) {
    final stored = data['mapsUrl']?.toString().trim();
    if (stored != null && stored.isNotEmpty) return stored;

    final lat = _asDouble(data['latitude']);
    final lng = _asDouble(data['longitude']);
    if (lat != null && lng != null) {
      return 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
    }
    return null;
  }

  static double? _asDouble(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  static int? _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }
}

class DashboardStats {
  final int branchCount;
  final int studentCount;
  final int huffazCount;

  const DashboardStats({
    this.branchCount = 0,
    this.studentCount = 0,
    this.huffazCount = 0,
  });

  String get branchLabel => '$branchCount';
  String get studentLabel => '$studentCount';
  String get huffazLabel => '$huffazCount';

  Map<String, dynamic> toMap() => {
        'branchCount': branchCount,
        'studentCount': studentCount,
        'huffazCount': huffazCount,
      };

  factory DashboardStats.fromMap(Map<String, dynamic> data) {
    return DashboardStats(
      branchCount: BranchProfile._asInt(data['branchCount']) ?? 0,
      studentCount: BranchProfile._asInt(data['studentCount']) ?? 0,
      huffazCount: BranchProfile._asInt(data['huffazCount']) ?? 0,
    );
  }
}

class BranchStats {
  final int studentCount;
  final int teacherCount;
  final int huffazCount;

  const BranchStats({
    this.studentCount = 0,
    this.teacherCount = 0,
    this.huffazCount = 0,
  });
}

class AboutInfo {
  final String instituteTitle;
  final String instituteSubtitle;
  final String instituteBody;
  final String missionTitle;
  final String missionSubtitle;
  final String missionBody;
  final List<String> missionPoints;
  final String address;
  final String email;
  final String phone;

  const AboutInfo({
    required this.instituteTitle,
    required this.instituteSubtitle,
    required this.instituteBody,
    required this.missionTitle,
    required this.missionSubtitle,
    required this.missionBody,
    required this.missionPoints,
    required this.address,
    required this.email,
    required this.phone,
  });

  static String _orDefault(String? value, String fallback) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? fallback : trimmed;
  }

  factory AboutInfo.fromMap(Map<String, dynamic> data) {
    try {
      return AboutInfo(
        instituteTitle: _orDefault(
          data['instituteTitle']?.toString() ?? data['title']?.toString(),
          defaultAboutInfo.instituteTitle,
        ),
        instituteSubtitle: _orDefault(
          data['instituteSubtitle']?.toString(),
          defaultAboutInfo.instituteSubtitle,
        ),
        instituteBody: _orDefault(
          data['instituteBody']?.toString() ?? data['description']?.toString(),
          defaultAboutInfo.instituteBody,
        ),
        missionTitle: _orDefault(
          data['missionTitle']?.toString(),
          defaultAboutInfo.missionTitle,
        ),
        missionSubtitle: _orDefault(
          data['missionSubtitle']?.toString(),
          defaultAboutInfo.missionSubtitle,
        ),
        missionBody: _orDefault(
          data['missionBody']?.toString(),
          defaultAboutInfo.missionBody,
        ),
        missionPoints: _parseMissionPoints(data['missionPoints']),
        address: _orDefault(
          data['address']?.toString(),
          defaultAboutInfo.address,
        ),
        email: _orDefault(data['email']?.toString(), defaultAboutInfo.email),
        phone: _orDefault(data['phone']?.toString(), defaultAboutInfo.phone),
      );
    } catch (_) {
      return defaultAboutInfo;
    }
  }

  static List<String> _parseMissionPoints(dynamic raw) {
    if (raw == null) return List<String>.from(defaultAboutInfo.missionPoints);

    if (raw is List) {
      final points = raw
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
      return points.isEmpty
          ? List<String>.from(defaultAboutInfo.missionPoints)
          : points;
    }

    if (raw is String && raw.trim().isNotEmpty) {
      final points = raw
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      return points.isEmpty
          ? List<String>.from(defaultAboutInfo.missionPoints)
          : points;
    }

    return List<String>.from(defaultAboutInfo.missionPoints);
  }

  AboutInfo copyWith({
    String? instituteTitle,
    String? instituteSubtitle,
    String? instituteBody,
    String? missionTitle,
    String? missionSubtitle,
    String? missionBody,
    List<String>? missionPoints,
    String? address,
    String? email,
    String? phone,
  }) {
    return AboutInfo(
      instituteTitle: instituteTitle ?? this.instituteTitle,
      instituteSubtitle: instituteSubtitle ?? this.instituteSubtitle,
      instituteBody: instituteBody ?? this.instituteBody,
      missionTitle: missionTitle ?? this.missionTitle,
      missionSubtitle: missionSubtitle ?? this.missionSubtitle,
      missionBody: missionBody ?? this.missionBody,
      missionPoints: missionPoints ?? this.missionPoints,
      address: address ?? this.address,
      email: email ?? this.email,
      phone: phone ?? this.phone,
    );
  }

  Map<String, dynamic> toMap() => {
        'instituteTitle': instituteTitle,
        'instituteSubtitle': instituteSubtitle,
        'instituteBody': instituteBody,
        'missionTitle': missionTitle,
        'missionSubtitle': missionSubtitle,
        'missionBody': missionBody,
        'missionPoints': missionPoints,
        'address': address,
        'email': email,
        'phone': phone,
      };
}

class DashboardContent {
  final List<HuffazEntry> huffaz;
  final List<NewsItem> news;
  final List<String> branches;
  final Map<String, BranchProfile> branchProfiles;
  final AboutInfo about;
  final DashboardStats stats;

  const DashboardContent({
    required this.huffaz,
    required this.news,
    required this.branches,
    required this.branchProfiles,
    required this.about,
    required this.stats,
  });

  DashboardContent copyWith({
    List<HuffazEntry>? huffaz,
    List<NewsItem>? news,
    List<String>? branches,
    Map<String, BranchProfile>? branchProfiles,
    AboutInfo? about,
    DashboardStats? stats,
  }) {
    return DashboardContent(
      huffaz: huffaz ?? this.huffaz,
      news: news ?? this.news,
      branches: branches ?? this.branches,
      branchProfiles: branchProfiles ?? this.branchProfiles,
      about: about ?? this.about,
      stats: stats ?? this.stats,
    );
  }

  Map<String, dynamic> toMap() => {
        'huffaz': huffaz.map((e) => e.toMap()).toList(),
        'news': news.map((e) => e.toMap()).toList(),
        'branches': branches,
        'branchProfiles': branchProfiles.map(
          (key, value) => MapEntry(key, value.toMap()),
        ),
        'about': about.toMap(),
        'stats': stats.toMap(),
      };

  factory DashboardContent.fromMap(Map<String, dynamic> data) {
    final rawProfiles = data['branchProfiles'];
    final profiles = <String, BranchProfile>{};
    if (rawProfiles is Map) {
      rawProfiles.forEach((key, value) {
        if (value is Map) {
          profiles[key.toString()] = BranchProfile.fromMap(
            key.toString(),
            Map<String, dynamic>.from(value),
          );
        }
      });
    }

    return DashboardContent(
      huffaz: (data['huffaz'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => HuffazEntry.fromMap(
              Map<String, dynamic>.from(e),
              id: e['id']?.toString(),
            ),
          )
          .toList(),
      news: (data['news'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => NewsItem.fromMap(
              Map<String, dynamic>.from(e),
              id: e['id']?.toString(),
            ),
          )
          .toList(),
      branches: (data['branches'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      branchProfiles: profiles,
      about: data['about'] is Map
          ? AboutInfo.fromMap(Map<String, dynamic>.from(data['about'] as Map))
          : defaultAboutInfo,
      stats: data['stats'] is Map
          ? DashboardStats.fromMap(
              Map<String, dynamic>.from(data['stats'] as Map),
            )
          : const DashboardStats(),
    );
  }
}

const AboutInfo defaultAboutInfo = AboutInfo(
  instituteTitle: 'معهد الفرقان للعلوم الشرعية',
  instituteSubtitle: 'ضمن جمعية شباب العطاء الجزيل - لبنان',
  instituteBody:
      'دور الفرقان للحفظ و التلاوة هي دور تعنى بحفظ و تلاوة القرآن الكريم في منطقة عكار - لبنان. '
      'تتبع دور الفرقان للحفظ و التلاوة لمعهد الفرقان للعلوم الشرعية, الذي يندرج في إطار جمعية شباب العطاء الجزيل. '
      'تأسس هذا المعهد في لبنان في العام 1427هـ \\ 2006مـ، و هو مؤسسة تختص في تقديم العلوم الشرعية للطلاب و الطالبات في المراحل الإعدادية و الثانوية.',
  missionTitle: 'دورنا في تحفيظ القرآن وتعليمه',
  missionSubtitle: 'مساهماتنا في بناء الأجيال',
  missionBody:
      'تعمل دور الفرقان للحفظ و التلاوة على تقديم تجربة تعليمية شاملة ومتميزة للطلاب في مجال تحفيظ القرآن الكريم وتعليمه. '
      'نحن نؤمن بأن التعليم الجيد لا يقتصر فقط على الحفظ والتلاوة، بل يمتد ليشمل تطوير مهارات الطالب وتنميته تربويًا وروحيًا.',
  missionPoints: [
    'العناية بإتقان التلاوة و الحفظ',
    'منح إجازة بالسند المتصل الى حضرة النبي ﷺ',
    'القيام بأنشطة ترفيهية و تربوية للطلاب',
  ],
  address: 'جمعية شباب العطاء الجزيل, البيرة - عكار, لبنان',
  email: 'douralfourkan@gmail.com',
  phone: '9610000000',
);

class DashboardContentService {
  static DashboardContent? _memoryCache;
  static DateTime? _memoryCacheAt;
  static DateTime? _statsCachedAt;
  static const _memoryCacheTtl = Duration(minutes: 5);
  static const _contentRefreshCooldown = Duration(minutes: 15);
  static const _statsCacheTtl = Duration(hours: 24);
  static const _diskCacheKey = 'dashboard_content_v1';
  static final _cacheUpdates = StreamController<DashboardContent>.broadcast();

  static Stream<DashboardContent> get onCacheUpdated => _cacheUpdates.stream;

  static void _publishCache() {
    final cached = _memoryCache;
    if (cached != null && !_cacheUpdates.isClosed) {
      _cacheUpdates.add(cached);
    }
    unawaited(_persistDiskCache());
  }

  static bool _isContentStale() {
    if (_memoryCacheAt == null) return true;
    return DateTime.now().difference(_memoryCacheAt!) >= _contentRefreshCooldown;
  }

  static bool _isStatsStale() {
    if (_statsCachedAt == null) return true;
    return DateTime.now().difference(_statsCachedAt!) >= _statsCacheTtl;
  }

  static Future<void> _persistDiskCache() async {
    final cached = _memoryCache;
    if (cached == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode({
        'savedAt': (_memoryCacheAt ?? DateTime.now()).toIso8601String(),
        if (_statsCachedAt != null)
          'statsCachedAt': _statsCachedAt!.toIso8601String(),
        'content': cached.toMap(),
      });
      await prefs.setString(_diskCacheKey, payload);
    } catch (_) {}
  }

  static Future<({DashboardContent content, DateTime savedAt, DateTime? statsCachedAt})?>
      _readDiskCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_diskCacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final contentRaw = decoded['content'];
      if (contentRaw is! Map) return null;
      final savedAt = DateTime.tryParse(decoded['savedAt']?.toString() ?? '');
      if (savedAt == null) return null;
      final statsCachedAt =
          DateTime.tryParse(decoded['statsCachedAt']?.toString() ?? '');
      return (
        content: DashboardContent.fromMap(Map<String, dynamic>.from(contentRaw)),
        savedAt: savedAt,
        statsCachedAt: statsCachedAt,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> invalidateCache() async {
    _memoryCache = null;
    _memoryCacheAt = null;
    _statsCachedAt = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_diskCacheKey);
    } catch (_) {}
  }

  static bool _sameBranchLists(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static Future<List<String>> refreshBranchesInCache() async {
    final branches = await refreshBranchesData();
    await syncBranchesList(branches);
    return branches;
  }

  static Future<void> syncBranchesList(List<String> branches) async {
    if (_memoryCache == null) return;
    if (_sameBranchLists(_memoryCache!.branches, branches)) return;

    final profiles = Map<String, BranchProfile>.from(_memoryCache!.branchProfiles);
    final missing =
        branches.where((branch) => !profiles.containsKey(branch)).toList();
    if (missing.isNotEmpty) {
      profiles.addAll(await fetchBranchProfiles(missing));
    }

    final prunedProfiles = <String, BranchProfile>{
      for (final branch in branches)
        branch: profiles[branch] ?? BranchProfile.fallback(branch),
    };
    final stats = await _fetchStatsFast(branches, prunedProfiles);

    _memoryCache = _memoryCache!.copyWith(
      branches: branches,
      branchProfiles: prunedProfiles,
      stats: stats,
    );
    _memoryCacheAt = DateTime.now();
    _publishCache();
  }

  static Future<DashboardContent> load({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _memoryCache != null &&
        _memoryCacheAt != null &&
        DateTime.now().difference(_memoryCacheAt!) < _memoryCacheTtl) {
      return _memoryCache!;
    }

    if (!forceRefresh) {
      final disk = await _readDiskCache();
      if (disk != null) {
        _memoryCache = disk.content;
        _memoryCacheAt = disk.savedAt;
        _statsCachedAt = disk.statsCachedAt;
        _publishCache();
        if (_isContentStale() || _isStatsStale()) {
          unawaited(_loadAndCache(forceStats: _isStatsStale()));
        }
        return disk.content;
      }
    }

    if (!forceRefresh && _memoryCache != null) {
      unawaited(_loadAndCache(forceStats: _isStatsStale()));
      return _memoryCache!;
    }

    return _loadAndCache(forceRefresh: forceRefresh, forceStats: true);
  }

  static Future<DashboardContent> _loadAndCache({
    bool forceRefresh = false,
    bool forceStats = false,
  }) async {
    try {
      final branches = await fetchBranchesData();

      final results = await Future.wait([
        fetchBranchProfiles(branches),
        _fetchHuffaz(),
        _fetchNews(),
        _fetchAbout(),
      ]);

      final profiles = results[0] as Map<String, BranchProfile>;
      final stats = await _fetchStatsFast(branches, profiles);
      _statsCachedAt = DateTime.now();

      final content = DashboardContent(
        huffaz: results[1] as List<HuffazEntry>,
        news: results[2] as List<NewsItem>,
        branches: branches,
        branchProfiles: profiles,
        about: results[3] as AboutInfo,
        stats: stats,
      );

      _memoryCache = content;
      _memoryCacheAt = DateTime.now();
      _publishCache();

      if (forceStats || forceRefresh || _isStatsStale()) {
        unawaited(_refreshStatsInBackground(branches, profiles));
      }

      return content;
    } catch (_) {
      final branches = await fetchBranchesData();
      return DashboardContent(
        huffaz: const [],
        news: const [],
        branches: branches,
        branchProfiles: const {},
        about: defaultAboutInfo,
        stats: DashboardStats(branchCount: branches.length),
      );
    }
  }

  static DashboardContent? peekCache() => _memoryCache;

  static Future<void> _refreshStatsInBackground(
    List<String> branches,
    Map<String, BranchProfile> profiles,
  ) async {
    try {
      final stats = await _fetchStatsLive(branches, profiles);
      if (_memoryCache != null) {
        _memoryCache = _memoryCache!.copyWith(stats: stats);
        _memoryCacheAt = DateTime.now();
        _statsCachedAt = DateTime.now();
        _publishCache();
      }
    } catch (_) {}
  }

  static Future<DashboardStats> _fetchStatsFast(
    List<String> branches,
    Map<String, BranchProfile> profiles,
  ) async {
    try {
      final manualStudentCount = await _fetchManualStudentCount();
      final cachedStudentTotal = _sumCachedStudentCounts(branches, profiles);
      final huffazCount = await firestore.FirebaseFirestore.instance
          .collection('dashboard_huffaz')
          .count()
          .get();

      return DashboardStats(
        branchCount: branches.length,
        studentCount: manualStudentCount ?? cachedStudentTotal ?? 0,
        huffazCount: huffazCount.count ?? 0,
      );
    } catch (_) {
      return DashboardStats(branchCount: branches.length);
    }
  }

  static Future<DashboardStats> _fetchStatsLive(
    List<String> branches,
    Map<String, BranchProfile> profiles,
  ) async {
    try {
      final manualStudentCount = await _fetchManualStudentCount();
      final cachedStudentTotal = _sumCachedStudentCounts(branches, profiles);
      final huffazCount = await firestore.FirebaseFirestore.instance
          .collection('dashboard_huffaz')
          .count()
          .get();

      return DashboardStats(
        branchCount: branches.length,
        studentCount: manualStudentCount ??
            cachedStudentTotal ??
            await _countStudentsAcrossBranches(branches),
        huffazCount: huffazCount.count ?? 0,
      );
    } catch (_) {
      return DashboardStats(branchCount: branches.length);
    }
  }

  static Future<int?> _fetchManualStudentCount() async {
    try {
      final doc = await firestore.FirebaseFirestore.instance
          .collection('dashboard_stats')
          .doc('overview')
          .get(const firestore.GetOptions(
            source: firestore.Source.serverAndCache,
          ));
      if (!doc.exists) return null;
      return BranchProfile._asInt(doc.data()?['studentCount']);
    } catch (_) {
      return null;
    }
  }

  /// Admin-managed total student count shown on the public dashboard.
  /// Stored for fast load without counting every branch live.
  static Future<void> updateManualStudentCount(int studentCount) async {
    final safeCount = studentCount < 0 ? 0 : studentCount;
    await firestore.FirebaseFirestore.instance
        .collection('dashboard_stats')
        .doc('overview')
        .set({
      'studentCount': safeCount,
      'updatedAt': firestore.FieldValue.serverTimestamp(),
    }, firestore.SetOptions(merge: true));

    if (_memoryCache != null) {
      final current = _memoryCache!.stats;
      _memoryCache = _memoryCache!.copyWith(
        stats: DashboardStats(
          branchCount: current.branchCount,
          studentCount: safeCount,
          huffazCount: current.huffazCount,
        ),
      );
      _memoryCacheAt = DateTime.now();
      _statsCachedAt = DateTime.now();
      _publishCache();
    }
  }

  static int? _sumCachedStudentCounts(
    List<String> branches,
    Map<String, BranchProfile> profiles,
  ) {
    var total = 0;
    for (final branch in branches) {
      final count = profiles[branch]?.cachedStudentCount;
      if (count == null) return null;
      total += count;
    }
    return total;
  }

  static Future<int> _countStudentsAcrossBranches(List<String> branches) async {
    if (branches.isEmpty) return 0;
    final perBranch = await Future.wait(
      branches.map(_countStudentsInBranch),
    );
    return perBranch.fold<int>(0, (sum, count) => sum + count);
  }

  static Future<int> _countStudentsInBranch(String branch) async {
    try {
      final sections = await firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(branch)
          .collection('sections')
          .get();
      if (sections.docs.isEmpty) return 0;

      final counts = await Future.wait(
        sections.docs.map(
          (section) => section.reference.collection('students').count().get(),
        ),
      );
      return counts.fold<int>(0, (sum, snap) => sum + (snap.count ?? 0));
    } catch (_) {
      return 0;
    }
  }

  static Future<Map<String, BranchProfile>> fetchBranchProfiles(
    List<String> branches,
  ) async {
    if (branches.isEmpty) return {};

    final entries = await Future.wait(
      branches.map((branch) async {
        try {
          final doc = await firestore.FirebaseFirestore.instance
              .collection('dashboard_branches')
              .doc(_branchDocId(branch))
              .get(const firestore.GetOptions(
                source: firestore.Source.serverAndCache,
              ));
          final profile = doc.exists
              ? BranchProfile.fromMap(branch, doc.data() ?? {})
              : BranchProfile.fallback(branch);
          return MapEntry(branch, profile);
        } catch (_) {
          return MapEntry(branch, BranchProfile.fallback(branch));
        }
      }),
    );

    return Map.fromEntries(entries);
  }

  static String _branchDocId(String branchName) =>
      branchName.replaceAll('/', '_').trim();

  static String branchStorageKey(String branchName, {String? stored}) {
    if (stored != null && stored.isNotEmpty) return stored;
    return _branchDocId(branchName).toLowerCase();
  }

  static Future<List<String>> fetchSectionsForBranch(String branchName) async {
    final branch = branchName.trim();
    if (branch.isEmpty) return const [];

    try {
      final snap = await firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(branch)
          .collection('sections')
          .get();
      return snap.docs
          .map((d) => d.id.trim())
          .where((name) => name.isNotEmpty)
          .toList()
        ..sort();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveBranchProfile(
    String branchName, {
    required String location,
    required String phone,
    required String email,
    String? description,
    String? storageKey,
    String? imageUrl,
    String? mapsUrl,
  }) async {
    final normalizedMapsUrl = mapsUrl?.trim() ?? '';
    await firestore.FirebaseFirestore.instance
        .collection('dashboard_branches')
        .doc(_branchDocId(branchName))
        .set({
      'name': branchName,
      'location': location,
      'phone': phone,
      'email': email,
      if (description != null) 'description': description,
      if (storageKey != null) 'storageKey': storageKey,
      if (imageUrl != null) 'imageUrl': imageUrl,
      'mapsUrl': normalizedMapsUrl.isEmpty
          ? firestore.FieldValue.delete()
          : normalizedMapsUrl,
      'updatedAt': firestore.FieldValue.serverTimestamp(),
    }, firestore.SetOptions(merge: true));
    _upsertBranchProfileInCache(
      branchName,
      location: location,
      phone: phone,
      email: email,
      description: description,
      storageKey: storageKey,
      imageUrl: imageUrl,
      mapsUrl: normalizedMapsUrl.isEmpty ? null : normalizedMapsUrl,
    );
  }

  static void _upsertBranchProfileInCache(
    String branchName, {
    required String location,
    required String phone,
    required String email,
    String? description,
    String? storageKey,
    String? imageUrl,
    String? mapsUrl,
  }) {
    if (_memoryCache == null) return;
    final existing = _memoryCache!.branchProfiles[branchName];
    final updated = BranchProfile(
      name: branchName,
      location: location,
      phone: phone,
      email: email,
      imageAsset: existing?.imageAsset ?? 'assets/branches_list.jpg',
      imageUrl: imageUrl ?? existing?.imageUrl,
      storageKey: storageKey ?? existing?.storageKey,
      description: description ?? existing?.description,
      mapsUrl: mapsUrl ?? existing?.mapsUrl,
      cachedStudentCount: existing?.cachedStudentCount,
      cachedTeacherCount: existing?.cachedTeacherCount,
    );
    final profiles = Map<String, BranchProfile>.from(
      _memoryCache!.branchProfiles,
    );
    profiles[branchName] = updated;
    _memoryCache = _memoryCache!.copyWith(branchProfiles: profiles);
    _memoryCacheAt = DateTime.now();
    _publishCache();
  }

  static Future<void> updateAbout(AboutInfo about) async {
    await firestore.FirebaseFirestore.instance
        .collection('dashboard_about')
        .doc('info')
        .set(about.toMap());
    if (_memoryCache != null) {
      _memoryCache = _memoryCache!.copyWith(about: about);
      _memoryCacheAt = DateTime.now();
      _publishCache();
    }
  }

  static Future<List<HuffazEntry>> _fetchHuffaz() async {
    try {
      final snapshot = await firestore.FirebaseFirestore.instance
          .collection('dashboard_huffaz')
          .limit(100)
          .get(const firestore.GetOptions(
            source: firestore.Source.serverAndCache,
          ));
      final list = snapshot.docs
          .map((doc) => HuffazEntry.fromMap(doc.data(), id: doc.id))
          .where((e) => e.name.isNotEmpty)
          .toList();
      list.sort((a, b) => b.year.compareTo(a.year));
      return list;
    } catch (_) {
      return const [];
    }
  }

  static Future<List<NewsItem>> _fetchNews() async {
    try {
      final snapshot = await firestore.FirebaseFirestore.instance
          .collection('dashboard_news')
          .limit(50)
          .get(const firestore.GetOptions(
            source: firestore.Source.serverAndCache,
          ));
      final list = snapshot.docs
          .map((doc) => NewsItem.fromMap(doc.data(), id: doc.id))
          .where((e) => e.title.isNotEmpty && e.title != 'مسودة')
          .toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    } catch (_) {
      return const [];
    }
  }

  static Future<AboutInfo> _fetchAbout() async {
    try {
      final doc = await firestore.FirebaseFirestore.instance
          .collection('dashboard_about')
          .doc('info')
          .get(const firestore.GetOptions(
            source: firestore.Source.serverAndCache,
          ));
      if (!doc.exists) return defaultAboutInfo;
      return AboutInfo.fromMap(doc.data() ?? {});
    } catch (_) {
      return defaultAboutInfo;
    }
  }

  static Future<String> addHuffaz({
    required String name,
    required String year,
    required String branch,
    String teacher = '',
    bool hasIjaza = false,
    String ijazaNote = '',
  }) async {
    final payload = {
      'name': name,
      'year': year,
      'branch': branch,
      'teacher': teacher,
      'hasIjaza': hasIjaza,
      'ijazaNote': hasIjaza ? ijazaNote : '',
    };
    final doc = await firestore.FirebaseFirestore.instance
        .collection('dashboard_huffaz')
        .add(payload);
    _upsertHuffazInCache(
      HuffazEntry(
        id: doc.id,
        name: name,
        year: year,
        branch: branch,
        teacher: teacher,
        hasIjaza: hasIjaza,
        ijazaNote: hasIjaza ? ijazaNote : '',
      ),
    );
    return doc.id;
  }

  static Future<void> updateHuffaz(
    String id, {
    required String name,
    required String year,
    required String branch,
    String teacher = '',
    bool hasIjaza = false,
    String ijazaNote = '',
  }) async {
    final payload = {
      'name': name,
      'year': year,
      'branch': branch,
      'teacher': teacher,
      'hasIjaza': hasIjaza,
      'ijazaNote': hasIjaza ? ijazaNote : '',
    };
    await firestore.FirebaseFirestore.instance
        .collection('dashboard_huffaz')
        .doc(id)
        .update(payload);
    _upsertHuffazInCache(
      HuffazEntry(
        id: id,
        name: name,
        year: year,
        branch: branch,
        teacher: teacher,
        hasIjaza: hasIjaza,
        ijazaNote: hasIjaza ? ijazaNote : '',
      ),
    );
  }

  static Future<void> deleteHuffaz(String id) async {
    await firestore.FirebaseFirestore.instance
        .collection('dashboard_huffaz')
        .doc(id)
        .delete();
    _removeHuffazFromCache(id);
  }

  static void _upsertHuffazInCache(HuffazEntry entry) {
    if (_memoryCache == null) return;
    final list = [
      ..._memoryCache!.huffaz.where((e) => e.id != entry.id),
      entry,
    ];
    list.sort((a, b) => b.year.compareTo(a.year));
    _memoryCache = _memoryCache!.copyWith(huffaz: list);
    _memoryCacheAt = DateTime.now();
    _publishCache();
  }

  static void _removeHuffazFromCache(String id) {
    if (_memoryCache == null) return;
    final list = _memoryCache!.huffaz.where((e) => e.id != id).toList();
    _memoryCache = _memoryCache!.copyWith(huffaz: list);
    _memoryCacheAt = DateTime.now();
    _publishCache();
  }

  static Future<String> addNews({
    required String title,
    required String body,
    required String date,
    String? imageUrl,
    String? imageStoragePath,
  }) async {
    final doc = await firestore.FirebaseFirestore.instance
        .collection('dashboard_news')
        .add({
      'title': title,
      'body': body,
      'date': date,
      if (imageUrl != null) 'imageUrl': imageUrl,
      if (imageStoragePath != null) 'imageStoragePath': imageStoragePath,
    });
    return doc.id;
  }

  static Future<void> updateNews(
    String id, {
    required String title,
    required String body,
    required String date,
    String? imageUrl,
    String? imageStoragePath,
    bool clearImage = false,
  }) async {
    final data = <String, dynamic>{
      'title': title,
      'body': body,
      'date': date,
    };
    if (clearImage) {
      data['imageUrl'] = firestore.FieldValue.delete();
      data['imageStoragePath'] = firestore.FieldValue.delete();
    } else {
      if (imageUrl != null) data['imageUrl'] = imageUrl;
      if (imageStoragePath != null) {
        data['imageStoragePath'] = imageStoragePath;
      }
    }
    await firestore.FirebaseFirestore.instance
        .collection('dashboard_news')
        .doc(id)
        .update(data);
  }

  static Future<NewsItem?> fetchNewsById(String id) async {
    final doc = await firestore.FirebaseFirestore.instance
        .collection('dashboard_news')
        .doc(id)
        .get();
    if (!doc.exists) return null;
    return NewsItem.fromMap(doc.data() ?? {}, id: doc.id);
  }

  static Future<void> deleteNews(String id) async {
    final item = await fetchNewsById(id);
    if (item?.imageStoragePath != null) {
      await NewsImageService.deleteImage(item!.imageStoragePath!);
    } else {
      await NewsImageService.deleteNewsFolder(id);
    }
    await firestore.FirebaseFirestore.instance
        .collection('dashboard_news')
        .doc(id)
        .delete();
  }

  static Future<BranchProfile> fetchBranchProfile(String branchName) async {
    try {
      final doc = await firestore.FirebaseFirestore.instance
          .collection('dashboard_branches')
          .doc(_branchDocId(branchName))
          .get();
      if (!doc.exists) return BranchProfile.fallback(branchName);
      return BranchProfile.fromMap(branchName, doc.data() ?? {});
    } catch (_) {
      return BranchProfile.fallback(branchName);
    }
  }

  static Future<BranchStats> fetchBranchStats(
    String branchName, {
    BranchProfile? profile,
  }) async {
    try {
      if (profile?.cachedStudentCount != null &&
          profile?.cachedTeacherCount != null) {
        final huffazCount = await firestore.FirebaseFirestore.instance
            .collection('dashboard_huffaz')
            .where('branch', isEqualTo: branchName)
            .count()
            .get();
        return BranchStats(
          studentCount: profile!.cachedStudentCount!,
          teacherCount: profile.cachedTeacherCount!,
          huffazCount: huffazCount.count ?? 0,
        );
      }

      final sections = await firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(branchName)
          .collection('sections')
          .get();

      if (sections.docs.isEmpty) {
        return const BranchStats();
      }

      final counts = await Future.wait(
        sections.docs.expand((section) => [
          section.reference.collection('students').count().get(),
          section.reference.collection('teachers').count().get(),
        ]),
      );

      var students = 0;
      var teachers = 0;
      for (var i = 0; i < counts.length; i += 2) {
        students += counts[i].count ?? 0;
        teachers += counts[i + 1].count ?? 0;
      }

      final huffazCount = await firestore.FirebaseFirestore.instance
          .collection('dashboard_huffaz')
          .where('branch', isEqualTo: branchName)
          .count()
          .get();

      firestore.FirebaseFirestore.instance
          .collection('dashboard_branches')
          .doc(_branchDocId(branchName))
          .set({
        'cachedStudentCount': students,
        'cachedTeacherCount': teachers,
        'statsUpdatedAt': firestore.FieldValue.serverTimestamp(),
      }, firestore.SetOptions(merge: true));

      return BranchStats(
        studentCount: students,
        teacherCount: teachers,
        huffazCount: huffazCount.count ?? 0,
      );
    } catch (_) {
      return const BranchStats();
    }
  }
}
