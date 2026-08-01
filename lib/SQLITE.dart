
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'dart:async';
import 'common_functions.dart';
import 'static_classes.dart';


// SQLITE
final sqlDatabaseHelper = SQLDatabaseHelper();

class SQLDatabaseHelper {
  static const _dbName = 'sql_database.db';
  static const _dbVersion = 3;
  static Database? _sqldatabase;

  // Table names
  static const String tableDirector = 'directors';
  static const String tableSupervisor = 'supervisors';
  static const String tableSection = 'sections';
  static const String tableStudent = 'students';
  static const String tablePart = 'parts';
  static const String tablePage = 'pages';
  static const String tableHomeworks = 'homeworks';
  static const String tableRecap = 'recap';
  static const String tableAttendances = 'attendance';
  static const String tablePendingGradeOps = 'pending_grade_ops';
  
  // Database instance getter
  Future<Database> get sqldatabase async {
    if (_sqldatabase != null) return _sqldatabase!;
    _sqldatabase = await _initDatabase();
    return _sqldatabase!;
  }

  // Open the database
  Future<Database> _initDatabase() async {
    return await openDatabase(
      p.join(await getDatabasesPath(), _dbName),
      version: _dbVersion,
      onCreate: (db, version) async {
      await _createCoreTables(db);
      await _createPendingGradeOpsTable(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createPendingGradeOpsTable(db);
        }
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE $tablePendingGradeOps ADD COLUMN toAya TEXT',
          );
          await db.execute(
            'ALTER TABLE $tablePendingGradeOps ADD COLUMN pagenumber TEXT',
          );
        }
      },
    );
  }

  Future<void> _createPendingGradeOpsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tablePendingGradeOps (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        studentID TEXT NOT NULL,
        branch TEXT NOT NULL,
        section TEXT NOT NULL,
        partID TEXT NOT NULL,
        pageID TEXT NOT NULL,
        opType TEXT NOT NULL,
        norr TEXT NOT NULL,
        selectedDate TEXT NOT NULL,
        pageCount REAL NOT NULL DEFAULT 1,
        toAya TEXT,
        pagenumber TEXT,
        createdAt TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_pending_grade_student ON $tablePendingGradeOps (studentID)',
    );
  }

  Future<void> _createCoreTables(Database db) async {
      await db.execute('''
        CREATE TABLE $tableDirector (
          directorID TEXT PRIMARY KEY,  -- Unique identifier for the director
          directorName TEXT NOT NULL            -- Director's name
        )
      ''');

      // Create Supervisor table
      await db.execute('''
        CREATE TABLE $tableSupervisor (
          supervisorID TEXT PRIMARY KEY,  -- Unique identifier for the supervisor
          supervisorName TEXT NOT NULL,             -- Supervisor's name
          branchName TEXT NOT NULL,
          directorID TEXT NOT NULL,
          FOREIGN KEY (directorID) REFERENCES $tableDirector(directorID) ON DELETE CASCADE
        )
      ''');

      // Create Section table
      await db.execute('''
        CREATE TABLE $tableSection (
          sectionName TEXT PRIMARY KEY,    -- Unique identifier for the section
          teacherName TEXT NOT NULL,     -- Teacher's name
          teacherGender TEXT,            -- Teacher's gender
          supervisorID TEXT NOT NULL,    -- References supervisorID
          FOREIGN KEY (supervisorID) REFERENCES $tableSupervisor (supervisorID) ON DELETE CASCADE
        )
      ''');

      // Create Student table
      await db.execute('''
        CREATE TABLE $tableStudent (
          studentID TEXT PRIMARY KEY,    -- Unique identifier for the student
          studentName TEXT NOT NULL,            -- Student's name
          birthday TEXT,                 -- Student's birthday
          studentGender TEXT,                   -- Student's gender
          sectionName TEXT NOT NULL,       -- References sectionID
          teacherName TEXT NOT NULL,       -- References sectionID
          studentPhone TEXT NOT NULL,       -- References sectionID

          FOREIGN KEY (sectionName) REFERENCES $tableSection (sectionName) ON DELETE CASCADE
        )
      ''');
      

      // Create Part table
      await db.execute('''
        CREATE TABLE $tablePart (
          partID TEXT NOT NULL,       -- Part number (1-30)
          studentID TEXT NOT NULL,       -- References studentID
          PRIMARY KEY (studentID, partID),   -- Composite primary key
          FOREIGN KEY (studentID) REFERENCES $tableStudent (studentID) ON DELETE CASCADE
        )
      ''');
      await db.execute('CREATE INDEX idx_studentID_parts ON $tablePart (studentID)');

      // Create Page table
      await db.execute('''
        CREATE TABLE $tablePage (
          pageID TEXT NOT NULL,       -- Page number (1-20)
          partID TEXT NOT NULL,       -- References partID
          studentID TEXT NOT NULL,       -- References studentID
          lastData TEXT,                 -- Stores the last updated data
          studyHistory TEXT,             -- Study history details
          toAya TEXT,                    -- Aya details
          pagenumber TEXT,                    -- Aya details
          PRIMARY KEY (studentID, partID, pageID),  -- Composite primary key
          FOREIGN KEY (partID) REFERENCES $tablePart (partID) ON DELETE CASCADE,
          FOREIGN KEY (studentID) REFERENCES $tableStudent (studentID) ON DELETE CASCADE
        );
      ''');
      await db.execute('CREATE INDEX idx_partID_pages ON $tablePage (partID)');

      // Create indexes for efficient queries
      await db.execute('CREATE INDEX idx_studentID_pages ON $tablePage (pageID)');

      // Create homeworks table with an index on studentID
        await db.execute('''
          CREATE TABLE $tableHomeworks (
            homeworkID TEXT NOT NULL,       -- Unique identifier for each homework
            studentID TEXT NOT NULL,        -- References studentID (Firestore ID)
            date TEXT NOT NULL,             -- Date of the homework in 'yyyy-MM-dd' format
            homeworkText TEXT NOT NULL,     -- Homework description or text
            FOREIGN KEY (studentID) REFERENCES $tableStudent (studentID) ON DELETE CASCADE
          )
        ''');

        // Create index on studentID for efficient look-up of homework by student
        await db.execute('CREATE INDEX idx_studentID_homeworks ON $tableHomeworks (studentID)');

        // Create index on date for efficient querying by date
        await db.execute('CREATE INDEX idx_date_homeworks ON $tableHomeworks (date)');

        // Create attendance table with an index on studentID
        await db.execute('''
          CREATE TABLE $tableAttendances (
            attendanceID TEXT NOT NULL,       
            studentID TEXT NOT NULL,        -- References studentID (Firestore ID)
            date TEXT NOT NULL,             -- Date of the homework in 'yyyy-MM-dd' format
            attendanceText TEXT NOT NULL,     -- Homework description or text

            PRIMARY KEY (attendanceID), -- Composite primary key to ensure unique homeworkID per date
            FOREIGN KEY (studentID) REFERENCES $tableStudent (studentID) ON DELETE CASCADE
          )
        ''');

        // Create index on studentID for efficient look-up of homework by student
        await db.execute('CREATE INDEX idx_studentID_attendances ON $tableAttendances (studentID)');

        // Create index on date for efficient querying by date
        await db.execute('CREATE INDEX idx_date_attendance ON $tableAttendances (date)');

        // Create recap table with an index on studentID
        await db.execute('''
          CREATE TABLE $tableRecap (
            recapID TEXT NOT NULL,       -- Unique identifier for each homework
            studentID TEXT NOT NULL,        -- References studentID (Firestore ID)
            date TEXT NOT NULL,             -- Date of the homework in 'yyyy-MM-dd' format
            recapText TEXT NOT NULL,     -- Homework description or text
            PRIMARY KEY (recapID, date), -- Composite primary key to ensure unique homeworkID per date
            FOREIGN KEY (studentID) REFERENCES $tableStudent (studentID) ON DELETE CASCADE
          )
        ''');

        // Create index on studentID for efficient look-up of recap by student
        await db.execute('CREATE INDEX idx_studentID_recap ON $tableRecap (studentID)');

        // Create index on date for efficient querying by date
        await db.execute('CREATE INDEX idx_date_recap ON $tableRecap (date)');
  }

  // Insert functions for student

Future<int> insertDirector(Map<String, dynamic> directorData) async {
  final db = await sqldatabase;
  try {
    return await db.insert(
      tableDirector,
      directorData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  } catch (e) {
    showToast('خطأ في إدخال المدير في SQL: $e');
    return -1;
  }
}

Future<int> insertSupervisor(Map<String, dynamic> supervisorData) async {
  final db = await sqldatabase;
  try {
    return await db.insert(
      tableSupervisor,
      supervisorData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  } catch (e) {
    showToast('خطأ في إدخال المشرف في SQL: $e');
    return -1;
  }
}
Future<int> insertSection(Map<String, dynamic> sectionData) async {
  final db = await sqldatabase;
  try {
    return await db.insert(
      tableSection,
      sectionData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  } catch (e) {
showToast('خطأ في إدخال الحلقة في SQL: $e');
    return -1;
  }
}

Future<int> deleteSection(String sectionName) async {
  final db = await sqldatabase;
  final name = sectionName.trim();
  if (name.isEmpty) return 0;
  try {
    // Students (and related rows) cascade via FK when enabled.
    await db.delete(
      tableStudent,
      where: 'sectionName = ?',
      whereArgs: [name],
    );
    return await db.delete(
      tableSection,
      where: 'sectionName = ?',
      whereArgs: [name],
    );
  } catch (e) {
    showToast('خطأ في حذف الحلقة من SQL: $e');
    return -1;
  }
}
Future<int> batchInsertSections(List<Map<String, dynamic>> sectionsData) async {
  final db = await sqldatabase;

  try {
    // Start a transaction
    return await db.transaction((txn) async {
      int successCount = 0;

      for (var sectionData in sectionsData) {

        // Ensure the sectionData contains the required fields
        if (!sectionData.containsKey('sectionName') ||
            !sectionData.containsKey('teacherName') ||
            !sectionData.containsKey('teacherGender') ||
            !sectionData.containsKey('supervisorID')) {
          throw Exception('Missing required fields in section data: $sectionData');
        }

        // Insert the data into the Section table
        await txn.insert(
          tableSection,
          {
            'sectionName': sectionData['sectionName'],
            'teacherName': sectionData['teacherName'],
            'teacherGender': sectionData['teacherGender'],
            'supervisorID': sectionData['supervisorID'],
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        successCount++;
      }

      return successCount; // Return the count of successful inserts
    });
  } catch (e) {
    showToast('خطأ في إدخال الحلقات دفعة واحدة: $e');

    return -1; // Return -1 to indicate failure
  }
}

Future<int> insertStudent(Map<String, dynamic> studentData) async {
  final db = await sqldatabase;
  try {
    return await db.insert(
      tableStudent,
      studentData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  } catch (e) {
    showToast('خطأ في إدخال الطالب في SQL: $e');
    return -1;
  }
}
Future<int> insertPart(Map<String, dynamic> partData) async {
  final db = await sqldatabase;
  try {
    return await db.insert(
      tablePart,
      partData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  } catch (e) {
    showToast('خطأ في إدخال الجزء في SQL: $e');
    return -1;
  }
}
Future<int> insertPage(Map<String, dynamic> pageData) async {
  final db = await sqldatabase;
  try {
    return await db.insert(
      tablePage,
      pageData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  } catch (e) {
showToast('خطأ في إدخال الصفحة في SQL: $e');
    return -1;
  }
}
Future<void> batchInsertParts(List<Map<String, dynamic>> partsBatch) async {
  final db = await sqldatabase;
  try {
    // Use a batch to insert multiple records
    await db.transaction((txn) async {
      for (var partData in partsBatch) {
        await txn.insert(
          tablePart,
          partData,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  } catch (e) {
showToast('خطأ في إدخال الجزء في SQL: $e');
  }
}
Future<void> batchInsertRecap(List<Map<String, dynamic>> recapBatch) async {
  final db = await sqldatabase;
  try {
    // Use a batch to insert multiple records
    await db.transaction((txn) async {
      for (var recapData in recapBatch) {
        await txn.insert(
          tableRecap,
          recapData,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  } catch (e) {
showToast('خطأ في إدخال الملخص في SQL: $e');
  }
}

Future<void> batchInsertPages(List<Map<String, dynamic>> pagesBatch) async {
  final db = await sqldatabase;
  try {
    // Use a batch to insert multiple records
    await db.transaction((txn) async {
      for (var pageData in pagesBatch) {
        await txn.insert(
          tablePage,
          pageData,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  } catch (e) {
    showToast('خطأ في إدخال الصفحات دفعة واحدة في SQL: $e');
  }
}
// Bulk insert for parts using a batch
Future<void> insertPartsBulk(List<Map<String, dynamic>> partsBatch) async {
  final db = await sqldatabase;
  try {
    // Using a transaction to ensure atomicity for multiple inserts
    await db.transaction((txn) async {
      for (var partData in partsBatch) {
        await txn.insert(
          tablePart,
          partData,
          conflictAlgorithm: ConflictAlgorithm.replace, // Handle conflicts
        );
      }
    });
  } catch (e) {
showToast('خطأ في إدخال الأجزاء دفعة واحدة في SQL: $e');
  }
}

// Bulk insert for pages using a batch
Future<void> insertPagesBulk(List<Map<String, dynamic>> pagesBatch) async {
  final db = await sqldatabase;
  try {
    // Using a transaction to ensure atomicity for multiple inserts
    await db.transaction((txn) async {
      for (var pageData in pagesBatch) {
        await txn.insert(
          tablePage,
          pageData,
          conflictAlgorithm: ConflictAlgorithm.replace, // Handle conflicts
        );
      }
    });
  } catch (e) {
    showToast('خطأ في إدخال الصفحات دفعة واحدة في SQL: $e');
  }
}

Future<int> insertHomework(Map<String, dynamic> homeworkData) async {
    final db = await sqldatabase;
    try {
      return await db.insert(
        tableHomeworks,
        homeworkData,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      showToast('خطأ في إدخال الواجب في SQL: $e');
      return -1;
    }
  }

Future<void> insertHomeworksBulk(List<Map<String, dynamic>> homeworkList) async {
  if (homeworkList.isEmpty) return;
  final db = await sqldatabase;
  try {
    await db.transaction((txn) async {
      for (final homeworkData in homeworkList) {
        await txn.insert(
          tableHomeworks,
          homeworkData,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  } catch (e) {
    showToast('خطأ في إدخال الواجبات دفعة واحدة في SQL: $e');
  }
}

Future<void> clearAllHomeworks(String studentID) async {
  final db = await sqldatabase;  // Obtenir l'instance de la base de données
  try {
    // Supprimer uniquement les devoirs associés au studentID
    await db.delete(
      tableHomeworks,
      where: 'studentID = ?',
      whereArgs: [studentID],
    );
  } catch (e) {
    showToast('خطأ في مسح الواجبات في SQL: $e');
  }
}

Future<int> insertAttendance(Map<String, dynamic> attendanceData) async {
    final db = await sqldatabase;
    try {
      return await db.insert(
        tableAttendances,
        attendanceData,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      showToast('خطأ في إدخال الحضور في SQL: $e');
      return -1;
    }
  }
Future<void> insertAttendanceBulk(List<Map<String, dynamic>> attendanceList) async {
  final db = await sqldatabase; // Assure-toi que `database` est bien une instance ouverte de SQLite

  await db.transaction((txn) async {
    final batch = txn.batch();
    
    for (var attendance in attendanceList) {
      batch.insert(
        tableAttendances,
        attendance,
        conflictAlgorithm: ConflictAlgorithm.replace, // Évite les doublons
      );
    }

    await batch.commit(noResult: true); // Améliore les performances en ne retournant pas les résultats
  });
}

Future<int> insertRecap(Map<String, dynamic> recapData) async {
    final db = await sqldatabase;
    try {
      return await db.insert(
        tableRecap,
        recapData,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
showToast('خطأ في إدخال الملخص في SQL: $e');
      return -1;
    }
  }

 Future<void> batchInsertStudents(List<Map<String, dynamic>> students) async {
    // Use a batch to execute multiple inserts in one transaction
      final db = await sqldatabase;

    final batch = db.batch();

    for (var student in students) {
      batch.insert(
        'students', // Replace with your table name
        student,
        conflictAlgorithm: ConflictAlgorithm.replace, // Adjust based on your needs
      );
    }

    await batch.commit(noResult: true); // Set noResult to true for better performance
  }
  
  Future<void> batchInsertTeachers(List<Map<String, dynamic>> teachers) async {
  final db = await sqldatabase;

  try {
    await db.transaction((txn) async {
      for (var teacher in teachers) {
        await txn.insert(
          tableSection,  // Replace with your actual table name if different
          teacher,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  } catch (e) {
showToast('خطأ في إدخال المعلمين دفعة واحدة في SQL: $e');

  }
}
  Future<void> batchInsertSupervisors(List<Map<String, dynamic>> supervisors) async {
    final db = await sqldatabase;

    try {
      await db.transaction((txn) async {
        for (var supervisor in supervisors) {
          await txn.insert(
            tableSupervisor, 
            supervisor,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      });
    } catch (e) {
showToast('خطأ في إدخال المشرفين دفعة واحدة في SQL: $e');

    }
  }

  // Query functions for student
  Future<List<Map<String, dynamic>>> getStudentInfoByName(String studentName) async {
    final db = await sqldatabase;
    try {
      return await db.query(
        tableStudent,
        where: 'studentName = ?',
        whereArgs: [studentName],
      );
    } catch (e) {
showToast('خطأ في جلب معلومات الطالب حسب الاسم: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getStudentParts(String studentID) async {
    final db = await sqldatabase;
    try {
      return await db.query(
        tablePart,
        where: 'studentID = ?',
        whereArgs: [studentID],
      );
    } catch (e) {
showToast('خطأ في جلب الأجزاء لـ studentID $studentID: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getPagesForStudentPart(String studentID, String partID) async {
    final db = await sqldatabase;
    try {
      return await db.query(
        tablePage,
        where: 'studentID = ? AND partID = ?',
        whereArgs: [studentID, partID],
      );
    } catch (e) {
showToast('خطأ في جلب الصفحات لـ studentID $studentID و partID $partID: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getSectionInfoByteacherName(String teacherName) async {
    final db = await sqldatabase;
    try {
      return await db.query(
        tableSection,
        where: 'teacherName = ?',
        whereArgs: [teacherName],
      );
    } catch (e) {
showToast('خطأ في جلب معلومات المعلم حسب الاسم: $e');
      return [];
    }
  }

  Future<List<String>> getstudentsNAMES(String sectionName) async {
    final db = await sqldatabase; // Assuming this is the SQLite database instance
    try {
      // Query the students table for the given sectionName
      final result = await db.query(
        tableStudent, // Table name
        columns: ['studentName'], // Only fetch the studentName column
        where: 'sectionName = ?', // SQL WHERE clause
        whereArgs: [sectionName], // Arguments for the WHERE clause
      );

      // Extract the studentName field as a list of strings
      return result.map((row) => row['studentName'] as String).toList();
    } catch (e) {
showToast('خطأ في جلب أسماء الطلاب حسب القسم: $e');
      return [];
    }
  }

  Future<List<Student>> getStudentsforteacher(String sectionName) async {
  final db = await sqldatabase;

  try {
    // Fetch all students in the specified section
    final List<Map<String, dynamic>> studentRecords = await db.query(
      tableStudent,
      where: 'sectionName = ?',
      whereArgs: [sectionName],
    );

    // If no students are found, return an empty list
    if (studentRecords.isEmpty) {
    showToast('لم يتم العثور على طلاب في القسم $sectionName.');
          return [];
        }

    // Prepare the list of students
    List<Student> students = [];

    // Loop through each student record
    for (final studentInfo in studentRecords) {
              final String studentID = studentInfo['studentID'];

              final List<Map<String, dynamic>> studentRecapRecords =
                  await sqlDatabaseHelper.getStudentRecap(studentID);

              final Map<String, Map<String, dynamic>> studentRecapMap = {};
              for (final recapRecord in studentRecapRecords) {
                final String date = recapRecord['date'];
                final String year = date.split('-')[0];
                final String month = date.split('-')[1];
                final String recapText = recapRecord['recapText'];

                final Map<String, dynamic> recapForYear =
                    studentRecapMap.putIfAbsent(year, () => {});

                recapForYear[month] = recapText;
              }

              final List<Map<String, dynamic>> studentPartsRecords =
                  await sqlDatabaseHelper.getStudentParts(studentID);
              final Map<String, dynamic> studentPartsMap = {};
              for (final part in studentPartsRecords) {
                final String partID = part['partID'];
                final List<Map<String, dynamic>> pages =
                    await sqlDatabaseHelper.getPagesForPart(studentID, partID);

                final Map<String, dynamic> pagesMap = {};
                for (final page in pages) {
                  final String pageID = page['pageID'] ?? 'Unknown';
                  pagesMap[pageID] = {
                    'pageID': pageID,
                    'lastDate': page['lastDate'] ?? 'Unknown',
                    'pagenumber': page['pagenumber'] ?? 'Unknown',
                    'toAya': page['toAya'] ?? 'Unknown',
                    ...page,
                  };
                }

                studentPartsMap[partID] = {
                  'partID': partID,
                  'pages': pagesMap,
                };
              }

              // Fetch homework data
              final List<Map<String, dynamic>> homeworkRecords = await getStudentHomeworks(studentID);
              
              final Map<String, dynamic> studentHomeworks = {};
                    for (final record in homeworkRecords) {
                      final String date = record['date'] ?? '';
                      final String homeworkID = record['homeworkID'] ?? '';
                      final String homeworkText = record['homeworkText'] ?? '';
                      if (date.isEmpty || homeworkID.isEmpty || homeworkText.isEmpty) continue;

                      studentHomeworks.putIfAbsent(date, () => {
                        'date': date,
                        'homeworks': <String, Map<String, dynamic>>{},
                      });

                      studentHomeworks[date]['homeworks'][homeworkID] = {
                        'homeworkID': homeworkID,
                        'homeworkText': homeworkText,
                      };
                    }

              // Fetch attendance data
              final List<Map<String, dynamic>> studentAttendancesRecords =
                  await sqlDatabaseHelper.getStudentAttendances(studentID);

              final Map<String, Map<String, dynamic>> studentAttendancesMap = {};
              for (final attendanceRecord in studentAttendancesRecords) {
                final String date = attendanceRecord['date']; // '$year-$date'
                final String year = date.split('-')[0]; // Extract the year
                final String monthDay = date.split('-').sublist(1).join('-'); // Extract "MM-DD"
                final bool isPresent = attendanceRecord['attendanceText'] == 'true'; // Convert to boolean

                // Ensure year is initialized
                final Map<String, dynamic> attendancesForYear =
                    studentAttendancesMap.putIfAbsent(year, () => {});

                // Add the attendance status for the specific date, ensuring false if not present
                attendancesForYear[monthDay] = isPresent ? true : false;
              }

             
              // Create a Student object and add to the list
              students.add(Student(
                studentInfo: Map<String, dynamic>.from(studentInfo),
                studentParts: Map<String, dynamic>.from(studentPartsMap),
                studentAttendances: Map<String, dynamic>.from(studentAttendancesMap),
                studentHomeworks: studentHomeworks,
                studentRecap: Map<String, dynamic>.from(studentRecapMap),
              ));
    }

    return students;
  } catch (e) {
    showToast('خطأ في جلب الطلاب من SQL: $e');
    return [];
  }
}

  Future<List<Student>> getStudentsforsupervisor(
    String sectionName, {
    bool includeRecap = true,
  }) async {
  final db = await sqldatabase;

  try {
    // Fetch all students in the specified section
    final List<Map<String, dynamic>> studentRecords = await db.query(
      tableStudent,
      where: 'sectionName = ?',
      whereArgs: [sectionName],
    );

    // If no students are found, return an empty list
    if (studentRecords.isEmpty) {
      return [];
    }

    // Prepare the list of students
    List<Student> students = [];
    final studentIds =
        studentRecords.map((r) => r['studentID']?.toString() ?? '').where((id) => id.isNotEmpty).toList();
    final recapsByStudent = includeRecap
        ? await getRecapsGroupedByStudent(studentIds)
        : const <String, Map<String, dynamic>>{};

    // Loop through each student record
    for (final studentInfo in studentRecords) {
      final String studentID = studentInfo['studentID'];

      students.add(Student(
        studentInfo: Map<String, dynamic>.from(studentInfo),
        studentParts: {},
        studentAttendances: {},
        studentHomeworks: {},
        studentRecap: Map<String, dynamic>.from(
          recapsByStudent[studentID] ?? const {},
        ),
      ));
    }

    return students;
  } catch (e) {
showToast('خطأ في جلب الطلاب من SQL: $e');

    return [];
  }
}

  Future<List<Map<String, dynamic>>> getPagesForPart(String studentID, String partID) async {
    final db = await sqldatabase;
    try {
      return await db.query(
        tablePage,
        where: 'studentID = ? AND partID = ?',
        whereArgs: [studentID, partID],
      );
    } catch (e) {
      showToast('خطأ في SQL أثناء جلب الصفحات للجزء $partID: $e');
      return [];
    }
  }

  /// Replace all memorization parts/pages for one student (keeps SQLite aligned with Firestore).
  Future<void> replaceStudentGradePartsInSqlite({
    required String studentID,
    required Map<String, dynamic> studentParts,
  }) async {
    final db = await sqldatabase;
    try {
      await db.transaction((txn) async {
        await txn.delete(
          tablePage,
          where: 'studentID = ?',
          whereArgs: [studentID],
        );
        await txn.delete(
          tablePart,
          where: 'studentID = ?',
          whereArgs: [studentID],
        );

        for (final entry in studentParts.entries) {
          final partId = entry.key.toString();
          final partVal = entry.value;
          if (partVal is! Map) continue;

          await txn.insert(
            tablePart,
            {
              'partID': partVal['partID']?.toString() ?? partId,
              'studentID': studentID,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );

          final pages = partVal['pages'];
          if (pages is! Map) continue;

          for (final pageEntry in pages.entries) {
            final pageVal = pageEntry.value;
            if (pageVal is! Map) continue;

            final history = pageVal['studyHistory'];
            String historyStr;
            if (history is List) {
              historyStr = history.map((e) => e.toString()).join(',');
            } else {
              historyStr = history?.toString() ?? '';
            }

            await txn.insert(
              tablePage,
              {
                'pageID': pageEntry.key.toString(),
                'partID': partVal['partID']?.toString() ?? partId,
                'studentID': studentID,
                'lastData': pageVal['lastData']?.toString() ?? '',
                'studyHistory': historyStr,
                'toAya': pageVal['toAya']?.toString() ?? '',
                'pagenumber': pageVal['pagenumber']?.toString() ?? '',
              },
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      });
    } catch (e) {
      showToast('خطأ في مزامنة الحفظ محليًا: $e');
    }
  }
  
 Future<List<Map<String, dynamic>>> getStudentHomeworks(String studentID) async {
  final db = await sqldatabase;
  try {
    List<Map<String, dynamic>> results = await db.query(
      tableHomeworks,
      where: 'studentID = ?',
      whereArgs: [studentID],
    );

        

    return results;
  } catch (e) {
    return [];
  }
}

 
  
  Future<List<Map<String, dynamic>>> getStudentAttendances(String studentID) async {
    final db = await sqldatabase;
    try {
      return await db.query(
        tableAttendances,
        where: 'studentID = ?',
        whereArgs: [studentID],
      );
    } catch (e) {
      return [];
    }
  }
   Future<List<Map<String, dynamic>>> getStudentRecap(String studentID) async {
    final db = await sqldatabase;
    try {
      return await db.query(
        tableRecap,
        where: 'studentID = ?',
        whereArgs: [studentID],
      );
    } catch (e) {
      return [];
    }
  }

  /// Loads recap rows for many students in one query (much faster than N queries).
  Future<Map<String, Map<String, dynamic>>> getRecapsGroupedByStudent(
    List<String> studentIds,
  ) async {
    if (studentIds.isEmpty) return {};

    final db = await sqldatabase;
    try {
      final placeholders = List.filled(studentIds.length, '?').join(',');
      final records = await db.query(
        tableRecap,
        where: 'studentID IN ($placeholders)',
        whereArgs: studentIds,
      );

      final grouped = <String, Map<String, Map<String, dynamic>>>{};
      for (final recapRecord in records) {
        final studentID = recapRecord['studentID']?.toString() ?? '';
        if (studentID.isEmpty) continue;

        final date = recapRecord['date']?.toString() ?? '';
        if (date.isEmpty) continue;

        final parts = date.split('-');
        if (parts.length < 2) continue;

        final year = parts[0];
        final month = parts[1];
        final recapText = recapRecord['recapText'];

        grouped
            .putIfAbsent(studentID, () => {})
            .putIfAbsent(year, () => {})[month] = recapText;
      }

      return grouped.map(
        (studentId, years) => MapEntry(
          studentId,
          years.map((year, months) => MapEntry(year, months)),
        ),
      );
    } catch (e) {
      return {};
    }
  }
 
 Future<List<Map<String, dynamic>>> getSupervisorInfo() async {
  final db = await sqldatabase;
  try {
    return await db.query(
      tableSupervisor, // Table containing supervisor data
    );
  } catch (e) {
    showToast('خطأ في SQL أثناء جلب معلومات المشرف: $e');
    return [];
  }
}
Future<List<Map<String, dynamic>>> getSectionsBySupervisorID(String supervisorID) async {
  final db = await sqldatabase;
  try {
    return await db.query(
      tableSection, // Table containing section data
      where: 'supervisorID = ?', // Filter by supervisor ID
      whereArgs: [supervisorID], // Argument for the query
    );
  } catch (e) {
showToast('خطأ في SQL أثناء جلب الأقسام للـ supervisorID $supervisorID: $e');
    return [];
  }
}
Future<List<Map<String, dynamic>>> getTeachersBySection(String sectionName) async {
  final db = await sqldatabase;
  try {
    return await db.query(
      tableSection, // Table containing teacher data
      where: 'sectionName = ?', // Filter by section name
      whereArgs: [sectionName], // Argument for the query
    );
  } catch (e) {
    showToast('خطأ في SQL أثناء جلب المعلمين للقسم $sectionName: $e');
    return [];
  }
}

 Future<List<Map<String, dynamic>>> getDirectorInfo() async {
  final db = await sqldatabase;
  try {
    return await db.query(
      tableDirector, // Table containing supervisor data
    );
  } catch (e) {
    showToast('خطأ في SQL أثناء جلب معلومات المدير: $e');
    return [];
  }
}
Future<List<Map<String, dynamic>>> getSupervisorsByDirectorID(String directorID) async {
  final Database db = await sqldatabase;
  
  return await db.query(
    'supervisors',  // Table name (adjust if needed)
    where: 'directorID = ?', 
    whereArgs: [directorID],
  );
}

  // Reset the database reference after deletion
  void resetDatabaseReference() {
    _sqldatabase = null;
  }

  Future<int> insertPendingGradeOp(Map<String, dynamic> op) async {
    final db = await sqldatabase;
    final row = Map<String, dynamic>.from(op);
    row['createdAt'] = DateTime.now().toIso8601String();
    return db.insert(tablePendingGradeOps, row);
  }

  Future<List<Map<String, dynamic>>> getPendingGradeOps({String? studentID}) async {
    final db = await sqldatabase;
    if (studentID != null && studentID.isNotEmpty) {
      return db.query(
        tablePendingGradeOps,
        where: 'studentID = ?',
        whereArgs: [studentID],
        orderBy: 'id ASC',
      );
    }
    return db.query(tablePendingGradeOps, orderBy: 'id ASC');
  }

  Future<int> countPendingGradeOps({String? studentID}) async {
    final db = await sqldatabase;
    if (studentID != null && studentID.isNotEmpty) {
      final result = await db.rawQuery(
        'SELECT COUNT(*) as c FROM $tablePendingGradeOps WHERE studentID = ?',
        [studentID],
      );
      return (result.first['c'] as int?) ?? 0;
    }
    final result =
        await db.rawQuery('SELECT COUNT(*) as c FROM $tablePendingGradeOps');
    return (result.first['c'] as int?) ?? 0;
  }

  Future<void> deletePendingGradeOpById(int id) async {
    final db = await sqldatabase;
    await db.delete(
      tablePendingGradeOps,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateStudentSection({
    required String studentID,
    required String sectionName,
    required String teacherName,
  }) async {
    final db = await sqldatabase;
    final id = studentID.trim();
    final section = sectionName.trim();
    final teacher = teacherName.trim();
    if (id.isEmpty || section.isEmpty) return;

    await db.update(
      tableStudent,
      {
        'sectionName': section,
        if (teacher.isNotEmpty) 'teacherName': teacher,
      },
      where: 'studentID = ?',
      whereArgs: [id],
    );
  }

  Future<void> updatePendingGradeOpsSection({
    required String studentID,
    required String sectionName,
  }) async {
    final db = await sqldatabase;
    final id = studentID.trim();
    final section = sectionName.trim();
    if (id.isEmpty || section.isEmpty) return;

    await db.update(
      tablePendingGradeOps,
      {'section': section},
      where: 'studentID = ?',
      whereArgs: [id],
    );
  }

  Future<void> deletePendingGradeOp({
    required String studentID,
    required String partID,
    required String pageID,
    required String opType,
    required String norr,
    required String selectedDate,
  }) async {
    final db = await sqldatabase;
    await db.delete(
      tablePendingGradeOps,
      where:
          'studentID = ? AND partID = ? AND pageID = ? AND opType = ? AND norr = ? AND selectedDate = ?',
      whereArgs: [studentID, partID, pageID, opType, norr, selectedDate],
    );
  }




}
