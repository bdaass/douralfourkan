import 'package:cloud_firestore/cloud_firestore.dart' as firestore;

import 'common_functions.dart';
import 'news_image_service.dart';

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
    try {
      final branches = await fetchBranchesData();
      final profiles = await fetchBranchProfiles(branches);
      final results = await Future.wait([
        _fetchHuffaz(),
        _fetchNews(),
        _fetchAbout(),
        _fetchStats(branches, profiles),
      ]);

      return DashboardContent(
        huffaz: results[0] as List<HuffazEntry>,
        news: results[1] as List<NewsItem>,
        branches: branches,
        branchProfiles: profiles,
        about: results[2] as AboutInfo,
        stats: results[3] as DashboardStats,
      );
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

  static Future<DashboardStats> _fetchStats(
    List<String> branches,
    Map<String, BranchProfile> profiles,
  ) async {
    try {
      final cachedStudentTotal = _sumCachedStudentCounts(branches, profiles);
      final huffazCount = await firestore.FirebaseFirestore.instance
          .collection('dashboard_huffaz')
          .count()
          .get();

      return DashboardStats(
        branchCount: branches.length,
        studentCount: cachedStudentTotal ??
            await _countStudentsAcrossBranches(branches),
        huffazCount: huffazCount.count ?? 0,
      );
    } catch (_) {
      return DashboardStats(branchCount: branches.length);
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
    final map = <String, BranchProfile>{};
    for (final branch in branches) {
      try {
        final doc = await firestore.FirebaseFirestore.instance
            .collection('dashboard_branches')
            .doc(_branchDocId(branch))
            .get();
        map[branch] = doc.exists
            ? BranchProfile.fromMap(branch, doc.data() ?? {})
            : BranchProfile.fallback(branch);
      } catch (_) {
        map[branch] = BranchProfile.fallback(branch);
      }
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
          .limit(100)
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
          .limit(50)
          .get();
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
