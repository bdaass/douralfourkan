import 'package:cloud_firestore/cloud_firestore.dart' as firestore;

import 'common_functions.dart';

class HuffazEntry {
  final String? id;
  final String name;
  final String year;
  final String branch;

  const HuffazEntry({
    this.id,
    required this.name,
    required this.year,
    required this.branch,
  });

  factory HuffazEntry.fromMap(Map<String, dynamic> data, {String? id}) {
    return HuffazEntry(
      id: id,
      name: data['name']?.toString() ?? '',
      year: data['year']?.toString() ?? '',
      branch: data['branch']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'year': year,
        'branch': branch,
      };
}

class NewsItem {
  final String? id;
  final String title;
  final String body;
  final String date;
  final List<String> imageUrls;
  final List<String> imageStoragePaths;

  const NewsItem({
    this.id,
    required this.title,
    required this.body,
    required this.date,
    this.imageUrls = const [],
    this.imageStoragePaths = const [],
  });

  factory NewsItem.fromMap(Map<String, dynamic> data, {String? id}) {
    final urls = data['imageUrls'];
    final paths = data['imageStoragePaths'];
    return NewsItem(
      id: id,
      title: data['title']?.toString() ?? '',
      body: data['body']?.toString() ?? '',
      date: data['date']?.toString() ?? '',
      imageUrls: urls is List
          ? urls.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
          : const [],
      imageStoragePaths: paths is List
          ? paths.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
          : const [],
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'body': body,
        'date': date,
        if (imageUrls.isNotEmpty) 'imageUrls': imageUrls,
        if (imageStoragePaths.isNotEmpty) 'imageStoragePaths': imageStoragePaths,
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
  final double? latitude;
  final double? longitude;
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
    this.latitude,
    this.longitude,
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
      latitude: _asDouble(data['latitude']),
      longitude: _asDouble(data['longitude']),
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

  Uri get mapsUri {
    if (latitude != null && longitude != null) {
      return Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
      );
    }
    return Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(location)}',
    );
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

  String get branchLabel => '+$branchCount';
  String get studentLabel => '+$studentCount';
  String get huffazLabel => '+$huffazCount';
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
  final String title;
  final String description;
  final String email;
  final String phone;

  const AboutInfo({
    required this.title,
    required this.description,
    required this.email,
    required this.phone,
  });

  factory AboutInfo.fromMap(Map<String, dynamic> data) {
    return AboutInfo(
      title: data['title']?.toString() ?? defaultAboutInfo.title,
      description: data['description']?.toString() ?? defaultAboutInfo.description,
      email: data['email']?.toString() ?? defaultAboutInfo.email,
      phone: data['phone']?.toString() ?? defaultAboutInfo.phone,
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'description': description,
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
}

const AboutInfo defaultAboutInfo = AboutInfo(
  title: 'دور الفرقان للحفظ والتلاوة',
  description:
      'دور الفرقان للحفظ والتلاوة هي دور تعنى بحفظ وتلاوة القرآن الكريم في منطقة عكار - لبنان. '
      'تتبع الدور لمعهد الفرقان للعلوم الشريعة ضمن إطار جمعية شباب العطاء الجزيل، '
      'وتضم أكثر من 1500 طالب وطالبة موزعين على فروع الدور.',
  email: 'douralfourkan@gmail.com',
  phone: '9610000000',
);

class DashboardContentService {
  static Future<DashboardContent> load() async {
    final branchesFuture = fetchBranchesData();
    final branches = await branchesFuture;
    final results = await Future.wait([
      _fetchHuffaz(),
      _fetchNews(),
      _fetchAbout(),
      _fetchStats(branches),
      fetchBranchProfiles(branches),
    ]);

    return DashboardContent(
      huffaz: results[0] as List<HuffazEntry>,
      news: results[1] as List<NewsItem>,
      branches: branches,
      branchProfiles: results[4] as Map<String, BranchProfile>,
      about: results[2] as AboutInfo,
      stats: results[3] as DashboardStats,
    );
  }

  static Future<DashboardStats> _fetchStats(List<String> branches) async {
    try {
      final counts = await Future.wait([
        _countStudentsAcrossBranches(branches),
        firestore.FirebaseFirestore.instance
            .collection('dashboard_huffaz')
            .count()
            .get(),
      ]);
      return DashboardStats(
        branchCount: branches.length,
        studentCount: counts[0] as int,
        huffazCount: (counts[1] as firestore.AggregateQuerySnapshot).count ?? 0,
      );
    } catch (_) {
      return DashboardStats(branchCount: branches.length);
    }
  }

  static Future<int> _countStudentsAcrossBranches(List<String> branches) async {
    if (branches.isEmpty) return 0;
    final perBranch = await Future.wait(
      branches.map(_countStudentsInBranch),
    );
    return perBranch.fold<int>(0, (sum, count) => sum + count);
  }

  static Future<int> _countStudentsInBranch(String branch) async {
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
  }

  static Future<Map<String, BranchProfile>> fetchBranchProfiles(
    List<String> branches,
  ) async {
    if (branches.isEmpty) return {};
    final snaps = await Future.wait(
      branches.map(
        (branch) => firestore.FirebaseFirestore.instance
            .collection('dashboard_branches')
            .doc(_branchDocId(branch))
            .get(),
      ),
    );
    final map = <String, BranchProfile>{};
    for (var i = 0; i < branches.length; i++) {
      final branch = branches[i];
      final doc = snaps[i];
      map[branch] = doc.exists
          ? BranchProfile.fromMap(branch, doc.data() ?? {})
          : BranchProfile.fallback(branch);
    }
    return map;
  }

  static String _branchDocId(String branchName) =>
      branchName.replaceAll('/', '_').trim();

  static String branchStorageKey(String branchName, {String? stored}) {
    if (stored != null && stored.isNotEmpty) return stored;
    return _branchDocId(branchName).toLowerCase();
  }

  static Future<List<String>> fetchSectionsForBranch(String branchName) async {
    try {
      final snap = await firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(branchName)
          .collection('sections')
          .get();
      return snap.docs.map((d) => d.id).toList()..sort();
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
    double? latitude,
    double? longitude,
  }) async {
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
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'updatedAt': firestore.FieldValue.serverTimestamp(),
    }, firestore.SetOptions(merge: true));
  }

  static Future<void> updateAbout(AboutInfo about) async {
    await firestore.FirebaseFirestore.instance
        .collection('dashboard_about')
        .doc('info')
        .set(about.toMap(), firestore.SetOptions(merge: true));
  }

  static Future<List<HuffazEntry>> _fetchHuffaz() async {
    try {
      final snapshot = await firestore.FirebaseFirestore.instance
          .collection('dashboard_huffaz')
          .get();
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
          .get();
      final list = snapshot.docs
          .map((doc) => NewsItem.fromMap(doc.data(), id: doc.id))
          .where((e) => e.title.isNotEmpty)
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
          .get();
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
  }) async {
    final doc = await firestore.FirebaseFirestore.instance
        .collection('dashboard_huffaz')
        .add({'name': name, 'year': year, 'branch': branch});
    return doc.id;
  }

  static Future<void> updateHuffaz(
    String id, {
    required String name,
    required String year,
    required String branch,
  }) async {
    await firestore.FirebaseFirestore.instance
        .collection('dashboard_huffaz')
        .doc(id)
        .update({'name': name, 'year': year, 'branch': branch});
  }

  static Future<void> deleteHuffaz(String id) async {
    await firestore.FirebaseFirestore.instance
        .collection('dashboard_huffaz')
        .doc(id)
        .delete();
  }

  static Future<String> addNews({
    required String title,
    required String body,
    required String date,
    List<String> imageUrls = const [],
    List<String> imageStoragePaths = const [],
  }) async {
    final doc = await firestore.FirebaseFirestore.instance
        .collection('dashboard_news')
        .add({
      'title': title,
      'body': body,
      'date': date,
      if (imageUrls.isNotEmpty) 'imageUrls': imageUrls,
      if (imageStoragePaths.isNotEmpty) 'imageStoragePaths': imageStoragePaths,
    });
    return doc.id;
  }

  static Future<void> updateNews(
    String id, {
    required String title,
    required String body,
    required String date,
    List<String>? imageUrls,
    List<String>? imageStoragePaths,
  }) async {
    await firestore.FirebaseFirestore.instance
        .collection('dashboard_news')
        .doc(id)
        .update({
      'title': title,
      'body': body,
      'date': date,
      if (imageUrls != null) 'imageUrls': imageUrls,
      if (imageStoragePaths != null) 'imageStoragePaths': imageStoragePaths,
    });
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
    await firestore.FirebaseFirestore.instance
        .collection('dashboard_news')
        .doc(id)
        .delete();
    if (item != null) {
      // Storage cleanup handled by caller with NewsImageService
    }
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
