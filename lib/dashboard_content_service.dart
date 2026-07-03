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

  const NewsItem({
    this.id,
    required this.title,
    required this.body,
    required this.date,
  });

  factory NewsItem.fromMap(Map<String, dynamic> data, {String? id}) {
    return NewsItem(
      id: id,
      title: data['title']?.toString() ?? '',
      body: data['body']?.toString() ?? '',
      date: data['date']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'body': body,
        'date': date,
      };
}

class BranchProfile {
  final String name;
  final String startDate;
  final String location;
  final String phone;
  final String email;
  final String imageAsset;
  final String? imageUrl;
  final String? storageKey;
  final String? description;

  const BranchProfile({
    required this.name,
    required this.startDate,
    required this.location,
    required this.phone,
    required this.email,
    this.imageAsset = 'assets/branches_list.jpg',
    this.imageUrl,
    this.storageKey,
    this.description,
  });

  factory BranchProfile.fromMap(String name, Map<String, dynamic> data) {
    return BranchProfile(
      name: name,
      startDate: data['startDate']?.toString() ?? '—',
      location: data['location']?.toString() ?? 'عكار — لبنان',
      phone: data['phone']?.toString() ?? defaultAboutInfo.phone,
      email: data['email']?.toString() ?? defaultAboutInfo.email,
      imageAsset: data['imageAsset']?.toString() ?? 'assets/branches_list.jpg',
      imageUrl: data['imageUrl']?.toString(),
      storageKey: data['storageKey']?.toString(),
      description: data['description']?.toString(),
    );
  }

  factory BranchProfile.fallback(String name) {
    return BranchProfile(
      name: name,
      startDate: '—',
      location: 'عكار — لبنان',
      phone: defaultAboutInfo.phone,
      email: defaultAboutInfo.email,
      storageKey: DashboardContentService.branchStorageKey(name),
    );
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

  String get branchLabel => branchCount > 0 ? '+$branchCount' : '—';
  String get studentLabel => studentCount > 0 ? '+$studentCount' : '—';
  String get huffazLabel => huffazCount > 0 ? '+$huffazCount' : '—';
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
  final AboutInfo about;
  final DashboardStats stats;

  const DashboardContent({
    required this.huffaz,
    required this.news,
    required this.branches,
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

const List<HuffazEntry> defaultHuffazList = [
  HuffazEntry(name: 'أحمد محمد', year: '2025', branch: 'البيرة'),
  HuffazEntry(name: 'فاطمة علي', year: '2025', branch: 'الدوسة'),
  HuffazEntry(name: 'محمد حسن', year: '2024', branch: 'تلمعيان'),
  HuffazEntry(name: 'سارة يوسف', year: '2024', branch: 'البيرة'),
  HuffazEntry(name: 'عمر خليل', year: '2023', branch: 'الدوسة'),
];

const List<NewsItem> defaultNewsList = [
  NewsItem(
    title: 'تخريج حفاظ جدد',
    date: '2025-01-15',
    body: 'أتم عدد من طلاب وطالبات الدور حفظ القرآن الكريم كاملًا بالسند المتصل خلال العام الدراسي الحالي.',
  ),
  NewsItem(
    title: 'افتتاح فصل دراسي جديد',
    date: '2024-10-01',
    body: 'انطلقت الحلقات في جميع فروع الدور باستقبال الطلاب والطالبات لمتابعة الحفظ والتلاوة.',
  ),
  NewsItem(
    title: 'مسابقة الحفظ السنوية',
    date: '2024-06-20',
    body: 'نظّم الدور مسابقة سنوية للحفظ والتلاوة بحضور المشرفين والأساتذة من مختلف الفروع.',
  ),
];

class DashboardContentService {
  static Future<DashboardContent> load() async {
    final branchesFuture = fetchBranchesData();
    final results = await Future.wait([
      _fetchHuffaz(),
      _fetchNews(),
      branchesFuture,
      _fetchAbout(),
      _fetchStats(branchesFuture),
    ]);

    return DashboardContent(
      huffaz: results[0] as List<HuffazEntry>,
      news: results[1] as List<NewsItem>,
      branches: results[2] as List<String>,
      about: results[3] as AboutInfo,
      stats: results[4] as DashboardStats,
    );
  }

  static Future<DashboardStats> _fetchStats(
    Future<List<String>> branchesFuture,
  ) async {
    try {
      final branches = await branchesFuture;
      final counts = await Future.wait([
        firestore.FirebaseFirestore.instance
            .collectionGroup('students')
            .count()
            .get(),
        firestore.FirebaseFirestore.instance
            .collection('dashboard_huffaz')
            .count()
            .get(),
      ]);
      return DashboardStats(
        branchCount: branches.length,
        studentCount: counts[0].count ?? 0,
        huffazCount: counts[1].count ?? 0,
      );
    } catch (_) {
      final branches = await branchesFuture;
      return DashboardStats(branchCount: branches.length);
    }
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
    String? startDate,
    String? description,
    String? storageKey,
    String? imageUrl,
  }) async {
    await firestore.FirebaseFirestore.instance
        .collection('dashboard_branches')
        .doc(_branchDocId(branchName))
        .set({
      'name': branchName,
      'location': location,
      'phone': phone,
      'email': email,
      if (startDate != null) 'startDate': startDate,
      if (description != null) 'description': description,
      if (storageKey != null) 'storageKey': storageKey,
      if (imageUrl != null) 'imageUrl': imageUrl,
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
      if (snapshot.docs.isEmpty) return defaultHuffazList;
      final list = snapshot.docs
          .map((doc) => HuffazEntry.fromMap(doc.data(), id: doc.id))
          .where((e) => e.name.isNotEmpty)
          .toList();
      list.sort((a, b) => b.year.compareTo(a.year));
      return list;
    } catch (_) {
      return defaultHuffazList;
    }
  }

  static Future<List<NewsItem>> _fetchNews() async {
    try {
      final snapshot = await firestore.FirebaseFirestore.instance
          .collection('dashboard_news')
          .get();
      if (snapshot.docs.isEmpty) return defaultNewsList;
      final list = snapshot.docs
          .map((doc) => NewsItem.fromMap(doc.data(), id: doc.id))
          .where((e) => e.title.isNotEmpty)
          .toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    } catch (_) {
      return defaultNewsList;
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
  }) async {
    final doc = await firestore.FirebaseFirestore.instance
        .collection('dashboard_news')
        .add({'title': title, 'body': body, 'date': date});
    return doc.id;
  }

  static Future<void> updateNews(
    String id, {
    required String title,
    required String body,
    required String date,
  }) async {
    await firestore.FirebaseFirestore.instance
        .collection('dashboard_news')
        .doc(id)
        .update({'title': title, 'body': body, 'date': date});
  }

  static Future<void> deleteNews(String id) async {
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

  static Future<BranchStats> fetchBranchStats(String branchName) async {
    try {
      final sections = await firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(branchName)
          .collection('sections')
          .get();

      var students = 0;
      var teachers = 0;
      for (final section in sections.docs) {
        final counts = await Future.wait([
          section.reference.collection('students').count().get(),
          section.reference.collection('teachers').count().get(),
        ]);
        students += counts[0].count ?? 0;
        teachers += counts[1].count ?? 0;
      }

      final huffazCount = await firestore.FirebaseFirestore.instance
          .collection('dashboard_huffaz')
          .where('branch', isEqualTo: branchName)
          .count()
          .get();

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
