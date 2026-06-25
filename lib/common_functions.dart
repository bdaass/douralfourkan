import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'dart:async';
import 'dart:developer';
import 'package:firebase_database/firebase_database.dart' as realtimedatabase;
import 'package:flutter/foundation.dart';
import 'dart:math' as math;
import 'package:url_launcher/url_launcher.dart';
import 'static_classes.dart';
import 'SQLITE.dart';
import 'pages/login.dart';
import 'pages/student_grade.dart';



final firestore.FirebaseFirestore firestore1 = firestore.FirebaseFirestore.instance;


// Calculate time difference in a human-readable format
String getTimeDifference(DateTime lastUpdate) {
  final now = DateTime.now();
  final difference = now.difference(lastUpdate);

  // First 10 seconds, show "الآن"
  if (difference.inSeconds < 10) return "الآن";

  // Time difference in Arabic
  if (difference.inSeconds < 60) return "${difference.inSeconds} ثواني مضت";
  if (difference.inMinutes < 60) return "${difference.inMinutes} دقائق مضت";
  if (difference.inHours < 24) return "${difference.inHours} ساعات مضت";
  return "${difference.inDays} أيام مضت";
}

void showToast(String message) {
  Fluttertoast.showToast(
    msg: message,
    toastLength: Toast.LENGTH_SHORT, // Duration: SHORT or LONG
    gravity: ToastGravity.BOTTOM,   // Position: BOTTOM, CENTER, or TOP
    backgroundColor: const Color.fromARGB(221, 8, 134, 97), // Background color of the toast
    textColor: Colors.white,        // Text color
    fontSize: 16.0,                 // Font size
  );
}

Future<List<String>> fetchBranchesData() async {
  List<String> fetchedBranches = [];
  try {
    // Fetch all documents in the 'brancheslist' collection
    final querySnapshot = await firestore.FirebaseFirestore.instance
        .collection('brancheslist')  // Collection name 'brancheslist'
        .get();                      // Get all documents in the collection

    // Loop through the documents in the collection
    for (var docSnapshot in querySnapshot.docs) {
      if (docSnapshot.exists) {
        final data = docSnapshot.data();
        if (data['name'] != null) {
          // Add the 'name' field from each document to the list
          fetchedBranches.add(data['name'].toString());
        }
      }
    }
  } catch (e) {
    debugPrint('Error fetching؛×؛×  branches: $e');
  }

  return fetchedBranches;
}

int calculateAge(String birthDateStr) {
  List<String> parts;
  parts = birthDateStr.replaceAll('/', '-').split('-');
  int day = int.parse(parts[2]);
  int month = int.parse(parts[1]);
  int year = int.parse(parts[0]);
  DateTime birthDate = DateTime(year, month, day); // Renamed the variable to avoid conflict

  DateTime currentDate = DateTime.now();
  int age = currentDate.year - birthDate.year;
  if (currentDate.month < birthDate.month ||
      (currentDate.month == birthDate.month && currentDate.day < birthDate.day)) {
    age--;
  }
  return age;
}

// Offline login logout
Future<void> saveAccountCredentials(String username, String password, String userType, String userBranch) async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.setString('username', username);
  await prefs.setString('password', password);
  await prefs.setString('userType', userType);
  await prefs.setString('userBranch', userBranch);
}
Future<void> removeAccountCredentials() async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.remove('username');
  await prefs.remove('password');
  await prefs.remove('userType');
  await prefs.remove('userBranch');
  await prefs.remove('lastupdate');
}

Future<void> deleteLocalDatabase() async {
  try {
    final dbPath = await getDatabasesPath();
    final dbFile = p.join(dbPath, 'sql_database.db');

    // Delete the database file
    await deleteDatabase(dbFile);
        // Reset the database reference in the helper class
    sqlDatabaseHelper.resetDatabaseReference();

  } catch (e) {
      showToast("خطأ في حذف قاعدة البيانات المحلية: $e");
     }
}

Future<String?> getSection({
  required String username, 
}) async {
    try {
      final sectionsSnapshot = await firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(globalcurrentuserbranch)
          .collection('sections')
          .get();

    final collectionName = globalcurrentusertype == 'student' ? 'students' : 'teachers';
      for (var sectionDoc in sectionsSnapshot.docs) {
        final studentsSnapshot = await firestore.FirebaseFirestore.instance
            .collection('branches')
            .doc(globalcurrentuserbranch)
            .collection('sections')
            .doc(sectionDoc.id)
            .collection(collectionName)
            .where('name', isEqualTo: username)
            .get();

        if (studentsSnapshot.docs.isNotEmpty) {
          return sectionDoc.id;
        }
      }

      showToast("الطالب غير موجود في أي حلقة.");
    } catch (e) {
        showToast("خطأ في جلب حلقة الطالب: $e");
    }
    return null;
  }

///////////////////////////////////// Sup/Dir statistics numbers
bool filterByAge(Map<String, dynamic> studentInfo, String ageFilter) {
  int age = calculateAge(studentInfo['birthday']); // Calculate the student's age
  switch (ageFilter) {
    case 'أقل من 6 سنوات':
      return age < 6;
    case 'أقل من 8 سنوات':
      return age < 8;
    case 'أقل من 10 سنوات':
      return age < 10;
    case 'أقل من 12 سنة':
      return age < 12;
    case 'أقل من 15 سنة':
      return age < 15;
    case 'أقل من 20 سنة':
      return age < 20;
    case 'أكثر من 20 سنة':
      return age > 20;
    default: // 'الكل'
      return true; // Show all students
  }
}
bool filterByLevel(int pages, String levelFilter) {
  switch (levelFilter) {
    case 'جزءين أو أقل': // Up to 2 parts (40 pages)
      return pages <= 2 * 20;
    case 'بين جزءين و 5 أجزاء': // Between 2 and 5 parts (40 to 100 pages)
      return pages > 2 * 20 && pages <= 5 * 20;
    case 'بين 5 و 10 أجزاء': // Between 5 and 10 parts (100 to 200 pages)
      return pages > 5 * 20 && pages <= 10 * 20;
    case 'بين 10 و 15 جزء': // Between 10 and 15 parts (200 to 300 pages)
      return pages > 10 * 20 && pages <= 15 * 20;
    case 'بين 15 و 20 جزء': // Between 15 and 20 parts (300 to 400 pages)
      return pages > 15 * 20 && pages <= 20 * 20;
    case 'أكثر من 20 جزء': // More than 20 parts (400+ pages)
      return pages > 20 * 20;
    case 'القرآن الكريم كاملاً': // Exactly 30 parts (600 pages)
      return pages == 30 * 20;
    default: // 'الكل'
      return true; // Show all students
  }
}

List <int> recap2levels(
  Map<String, dynamic> studentRecap, {
  String? selectedYear,
  String? selectedMonth,
}) {
  int totalN = 0;
  int totalR = 0;

  // Map Arabic month names to their corresponding numeric values
  Map<String, String> arabicMonthToNumber = {
    "كانون الثاني": "01",
    "شباط": "02",
    "آذار": "03",
    "نيسان": "04",
    "أيار": "05",
    "حزيران": "06",
    "تموز": "07",
    "آب": "08",
    "أيلول": "09",
    "تشرين الأول": "10",
    "تشرين الثاني": "11",
    "كانون الأول": "12",
  };

  // Convert the selected Arabic month to its corresponding number
  String? selectedMonthNumber = selectedMonth != null && selectedMonth != "كل الأشهر"
      ? arabicMonthToNumber[selectedMonth]
      : null;

  // Iterate over all years in the recap map
  studentRecap.forEach((year, monthsData) {
    // Include all years if "كل السنوات" is selected, otherwise filter by selected year
    if (selectedYear != null && selectedYear != "كل السنوات" && year != selectedYear) {
      return;
    }

    // Iterate over all months for the current year
    monthsData.forEach((month, textData) {
      // Normalize the month to handle "1", "01", etc.
      String normalizedMonth = month.padLeft(2, '0');

      // Include all months if "كل الأشهر" is selected, otherwise filter by selected month
      if (selectedMonthNumber != null && normalizedMonth != selectedMonthNumber) {
        return;
      }

      // Check if the textData contains the 'N' value
      RegExp regExp = RegExp(r'N-([\d.]+)');
      var match = regExp.firstMatch(textData);
      if (match != null) {
        totalN += double.parse(match.group(1)!).ceil();
      }
      
       // Check if the textData contains the 'N' value
      RegExp regExpR =RegExp(r'R-([\d.]+)');
      var matchR = regExpR.firstMatch(textData);

      if (matchR != null) {
        // If a match is found, extract the number and add it to the total
        totalR += double.parse(matchR.group(1)!).ceil();

      }
    });
  });
  return [totalN, totalR];
}

List<int> recap2absence(
  Map<String, dynamic> studentRecap, {
  String? selectedYear,
  String? selectedMonth,
}) {
  int totalA = 0;  // Total Absence
  int totalP = 0;  // Total Present

  // Map Arabic month names to their corresponding numeric values
  Map<String, String> arabicMonthToNumber = {
    "كانون الثاني": "01",
    "شباط": "02",
    "آذار": "03",
    "نيسان": "04",
    "أيار": "05",
    "حزيران": "06",
    "تموز": "07",
    "آب": "08",
    "أيلول": "09",
    "تشرين الأول": "10",
    "تشرين الثاني": "11",
    "كانون الأول": "12",
  };

  // Convert the selected Arabic month to its corresponding number
  String? selectedMonthNumber = selectedMonth != null && selectedMonth != "كل الأشهر"
      ? arabicMonthToNumber[selectedMonth]
      : null;

  // Iterate over all years in the recap map
  studentRecap.forEach((year, monthsData) {
    // Include all years if "كل السنوات" is selected, otherwise filter by selected year
    if (selectedYear != null && selectedYear != "كل السنوات" && year != selectedYear) {
      return;
    }

    // Iterate over all months for the current year
    monthsData.forEach((month, textData) {
      // Normalize the month to handle "1", "01", etc.
      String normalizedMonth = month.padLeft(2, '0');

      // Include all months if "كل الأشهر" is selected, otherwise filter by selected month
      if (selectedMonthNumber != null && normalizedMonth != selectedMonthNumber) {
        return;
      }

      // Check for the 'A' (absence) and 'P' (present) markers in the textData
      RegExp regExpA = RegExp(r'A-(\d+)'); // For absence
      RegExp regExpP = RegExp(r'P-(\d+)'); // For present

      var matchA = regExpA.firstMatch(textData);
      var matchP = regExpP.firstMatch(textData);

      if (matchA != null) {
        // If an absence match is found, add it to totalA
        totalA += int.parse(matchA.group(1)!);
      }

      if (matchP != null) {
        // If a present match is found, add it to totalP
        totalP += int.parse(matchP.group(1)!);
      }
    });
  });

  // Calculate totalAPlusP by adding totalP to totalA
  int totalAPlusP = totalA + totalP;

  // Calculate the third value: 1 if totalA is more than 50% of totalAPlusP, otherwise 0
  int percentageFlag = 0;
  if (totalAPlusP > 0 && totalA / totalAPlusP > 0.5) {
    percentageFlag = 1;
  }

  // Return the totals as a list [totalA, totalA+P, percentageFlag]
  return [totalA, totalAPlusP, percentageFlag];
}
Widget buildTableHeader(String text) {
  return Container(
    alignment: Alignment.center,
    padding: EdgeInsets.symmetric(vertical: 5, horizontal: 5),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: Colors.grey, width: 1)),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: Colors.black,
      ),
    ),
  );
}
Widget buildTableCell(String text) {
  return Container(
    alignment: Alignment.center,
    padding: EdgeInsets.symmetric(vertical: 5, horizontal: 5),
    child: Text(
      text,
      style: TextStyle(fontSize: 16, fontWeight: FontWeight.normal),
    ),
  );
}
class GenderDistributionPainter extends CustomPainter {
  final double malePercentage;
  final double femalePercentage;

  GenderDistributionPainter(this.malePercentage, this.femalePercentage);

  @override
  void paint(Canvas canvas, Size size) {
    final double radius = size.width / 2;
    final Offset center = Offset(size.width / 2, size.height / 2);

    // Paints with gradient for a 3D effect
    final Paint malePaint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.blue.shade700, Colors.blue.shade300],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    final Paint femalePaint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.pink.shade700, Colors.pink.shade300],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    // Shadow effect for 3D look
    final Paint shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.1)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10);

    // Calculate the sweep angles for the arcs
    final double maleSweepAngle = (malePercentage / 100) * 2 * math.pi;
    final double femaleSweepAngle = (femalePercentage / 100) * 2 * math.pi;

    // Shadow layer
    canvas.drawCircle(center, radius + 10, shadowPaint);

    // Draw male arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Start at the top
      maleSweepAngle,
      true, // Filled arc
      malePaint,
    );

    // Draw female arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2 + maleSweepAngle, // Start where the male arc ends
      femaleSweepAngle,
      true, // Filled arc
      femalePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true; // Always repaint for dynamic updates
  }
}
/////////////////////////////
List<String> getYears() {
  int currentYear = DateTime.now().year;
  return List<String>.generate(2, (index) => (currentYear - index).toString());
}
List<String> getArabicMonths() {
  return [
    "كانون الثاني",
    "شباط",
    "آذار",
    "نيسان",
    "أيار",
    "حزيران",
    "تموز",
    "آب",
    "أيلول",
    "تشرين الأول",
    "تشرين الثاني",
    "كانون الأول",
  ];
}

//////////////////////////////////////////////////////////////////////////////////////////////////////////////////// LOG out

Future<void> logout(String studentID) async {
    // Show confirmation dialog
    bool? shouldLogout = await showLogoutConfirmation(studentID);

    if (shouldLogout ?? false) {
      navigatorKey.currentState?.pushReplacementNamed('/login');
    }
  }
Future<bool?> showLogoutConfirmation(String studentID) async {
    // Ensure that navigatorKey's context is valid before showing the dialog
    if (navigatorKey.currentContext != null) {
      return showDialog<bool>(
        context: navigatorKey.currentContext!,
        barrierDismissible: false, // Prevent dismissing by tapping outside the dialog
        builder: (BuildContext context) {
          return AlertDialog(
            title: Text('تأكيد تسجيل الخروج'),
            content: Text('هل فعلا تريد تسجيل الخروج؟'),
            actions: <Widget>[
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop(false); // User pressed No
                },
                child: Text('كلا'),
              ),
              TextButton(
                onPressed:  () async {
                  if(!kIsWeb){
                    await firestore.FirebaseFirestore.instance.terminate();
                    await firestore.FirebaseFirestore.instance.clearPersistence();
                  }
                  await removeAccountCredentials();
                  if(!kIsWeb){
                    await deleteLocalDatabase();
                  }


                  globalcurrentusername = "";
                  globalcurrentuserbranch = "";
                  globalcurrentusertype="";

                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => LoginLayout()), // Replace LoginPage() with your actual login screen widget
                    );
                },
                child: Text('نعم'),
              ),
            ],
          );
        },
      );
    }
    return false; // Default to false if context is unavailable
  }

//Enable Firestore's offline persistence (firestore)
void enableOfflinePersistence() {
    firestore1.settings = const firestore.Settings(
      persistenceEnabled: true, // Ensures offline caching
      cacheSizeBytes: firestore.Settings.CACHE_SIZE_UNLIMITED,
    );
  }

///////////////////////////////////////////////////////////////////////////////////////////////// Student / teacher widget
Widget buildCardButton(BuildContext context, {required Widget icon, required String label, required VoidCallback onPressed, required double width, required double height, required double iconSize}){
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          width: width,
          height: height,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [

            SizedBox(
              width: iconSize,
              height: iconSize,
              child: icon is Image
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(5), // Optional styling for images
                      child: FittedBox(
                        fit: BoxFit.cover,
                        child: icon,
                      ),
                    )
                  : icon, // Pass icon directly if it's not an Image
            ),
              const SizedBox(height: 5),
              Text(
                label,
                style: const TextStyle(fontSize: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }

//ٍ grade level
Widget buildProgressBar(int itemNumber, Map<String, dynamic> studentParts) {
AllPartsBorders borders = AllPartsBorders();
List<String> pageslevels = List.generate(1, (i) {
  Map<String, double> border = borders.getBorders(i + 1);
  double difference = border['end']! - border['start']! + 1;
  
  return List.generate(difference.toInt(), (j) => "0");})
  .first;  
// Process only the part corresponding to itemNumber
studentParts.forEach((partKey, partValue) {
  // showToast("${partValue['pages']}" );
  // Extract part index
  int partIndex = int.tryParse(partKey.replaceAll(RegExp(r'\D'), '')) ?? 0;
  
  if (partIndex == itemNumber && partValue is Map<String, dynamic>) {
    // Extract 'pages' map for the selected part
    final Map<String, dynamic> pages = partValue['pages'] ?? {};
    
    // Iterate through each page in the 'pages' map
    pages.forEach((pageKey, pageDoc) {
      if (pageDoc is Map<String, dynamic>) {
        // Extract 'lastDate' field
        final String lastDate = pageDoc['lastData'] ?? 'Unknown';
        
        // Parse pageKey to get the page index
        int pageIndex = int.tryParse(pageKey.replaceAll(RegExp(r'\D'), '')) ?? 0;
        
        // Get the border for this part
        Map<String, double> border = borders.getBorders(partIndex);
        
        // Ensure indices are within bounds
        if (pageIndex >= border['start']! && pageIndex <= border['end']!) {
          int adjustedIndex = pageIndex - border['start']!.toInt();
          if (adjustedIndex >= 0 && adjustedIndex < pageslevels.length) {
            pageslevels[adjustedIndex] = lastDate; // Update Pageslevels with lastDate

          }
        }
      }
    });
  }
});


// Show the updated Pageslevels

// Replace each level based on the date
List<int> processedLevels = pageslevels.map((pageslevels) {
  return pageslevels == "0" ? 0 : getLevelFromDate(pageslevels); // Map "0" to 0, else get level from date
}).toList();

// Calculate the sum of non-zero levels
int sumOfNonZeroSegments = processedLevels.where((level) => level > 0).length;

// Return a widget showing the processed levels and sum
return SizedBox(
  width: 70,  // Size of the SizedBox
  height: 70, // Size of the SizedBox
  child: Stack(
    alignment: Alignment.center, // Align text in the center
    children: [
      CustomPaint(
        size: const Size(70, 70),
        painter: CustomPainterWithMethod(processedLevels), // Custom painter for processed levels
      ),
      Text(
        '$sumOfNonZeroSegments', // Display sum of non-zero levels
        style: const TextStyle(
          fontSize: 16, // Font size for text inside the circle
          fontWeight: FontWeight.bold,
          color: Colors.black, // Text color
        ),
      ),
    ],
  ),
);

}
Color getColorForLevel(
  Map<String, dynamic> studentParts,
  String sourat,
  String juz,
) {
  String? lastData;
  int level = 0;

  // Parcourir les données des parties de l'étudiant
  studentParts.forEach((partID, pageDoc) {
    if (juz == partID) {
      if (pageDoc is Map<String, dynamic>) {
        pageDoc["pages"].forEach((suratname, suratData) {
          if (suratname == sourat) {
            lastData = suratData["lastData"];
            if (lastData != null) {
              // Diviser la chaîne de date en année, mois, jour
              List<String> dateParts = lastData!.split('-');
              int year = int.parse(dateParts[0]);
              int month = int.parse(dateParts[1]);
              int day = int.parse(dateParts[2]);

              // Créer un objet DateTime à partir des valeurs parsées
              DateTime parsedDate = DateTime(year, month, day);
              DateTime currentDate = DateTime.now();

              // Calculer la différence en jours
              int daysDifference = currentDate.difference(parsedDate).inDays;
              // Définir le niveau en fonction de la différence
              if (daysDifference < 30) {
                level = 1; // Less than 30 days
              } else if (daysDifference <= 60) {
                level = 2; // Between 31 and 60 days
              } else {
                level = 3; // More than 60 days
              }
            }
          }
        });
      }
    }
  });

  // Retourner la couleur correspondante au niveau
  switch (level) {
    case 0:
      return const Color.fromARGB(255, 235, 235, 235); // Gris pour niveau 0
    case 1:
      return const Color.fromARGB(255, 181, 253, 183); // Vert pour niveau 1
    case 2:
      return const Color.fromARGB(255, 250, 216, 165); // Orange pour niveau 2
    case 3:
      return const Color.fromARGB(255, 255, 152, 144); // Rouge pour niveau 3
    default:
      return const Color.fromARGB(255, 2, 1, 1); // Couleur par défaut (gris foncé)
  }
}
Color _getothersColorForLevel(int level) {
  switch (level) {
    case 0:
      return const Color.fromARGB(255, 235, 235, 235); // Grey color for level 0
    case 1:
      return const Color.fromARGB(255, 2, 151, 7); // Green color for level 1
    case 2:
      return const Color.fromARGB(255, 245, 193, 135); // Orange color for level 2
    case 3:
      return const Color.fromARGB(255, 250, 36, 20); // Red color for level 3
    default:
      return const Color.fromARGB(255, 2, 1, 1); // Default to grey if something goes wrong
  }
}
int getLevelFromDate(String dateString) {
    try {
      // Split the date string into year, month, day
      List<String> dateParts = dateString.split('-');
      int year = int.parse(dateParts[0]);
      int month = int.parse(dateParts[1]);
      int day = int.parse(dateParts[2]);
      // Create DateTime object from the parsed values
      DateTime parsedDate = DateTime(year, month, day);
        DateTime currentDate = DateTime.now();
      // Calculate the difference in months

              // Calculer la différence en jours
      int daysDifference = currentDate.difference(parsedDate).inDays;

      // Determine the level based on the difference
      // Déterminer le niveau en fonction de la différence en jours
      if (daysDifference < 30) {
        return 1; // Moins de 30 jours
      } else if (daysDifference >= 30 && daysDifference <= 60) {
        return 2; // Entre 31 et 60 jours
      } else {
        return 3; // Plus de 60 jours
      }
    } catch (e) {
      // If the date is invalid, return level 3 as a fallback
      return 3;
    }
  }
void _paintSegmentedCircularProgressBar(Canvas canvas, Size size, List<int> levels) {
  final double centerX = size.width / 2;
  final double centerY = size.height / 2;
  final double radius = size.width / 2;
  final double strokeWidth = 8;

  final Paint paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.butt;

  // Divide the circle into 20 equal segments
  const int totalSegments = 20;
  final double sweepAngle = (2 * 3.14159265359) / totalSegments;
  final double startAngleOffset = -3.14159265359 / 2; // Start at the top

  for (int i = 0; i < totalSegments; i++) {
    paint.color = _getothersColorForLevel(levels[i]);

    canvas.drawArc(
      Rect.fromCircle(center: Offset(centerX, centerY), radius: radius - strokeWidth / 2),
      startAngleOffset + i * sweepAngle, // Start angle for the current segment
      sweepAngle - 0.01, // Add a small gap between segments
      false,
      paint,
    );
  }
}
class CustomPainterWithMethod extends CustomPainter {
  final List<int> levels;

  CustomPainterWithMethod(this.levels);

  @override
  void paint(Canvas canvas, Size size) {
    _paintSegmentedCircularProgressBar(canvas, size, levels);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
//ٍ grade history
Widget buildStudyHistoryDisplay(Map<String, dynamic> studentParts) {
  final groupedCounts = getGroupedCounts(studentParts);

  if (groupedCounts.isEmpty) {
    return Text(
      'لا توجد بيانات متاحة', // Arabic for "No data available"
      style: TextStyle(fontSize: 16.0, color: Colors.black),
      textDirection: TextDirection.rtl, // Set text direction to RTL
    );
  }

  return SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.all(1.0),
      
      child: Directionality(
        textDirection: TextDirection.rtl, // Overall direction set to RTL
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
        
        
          children:
          
           groupedCounts.entries.map((yearEntry) {
            final year = yearEntry.key;
            final months = yearEntry.value;

            // Calculate maxCount for the current year
            int maxCount = 1;
             months.forEach((month, counts) {
              maxCount = [
                maxCount,
                (counts['N'] ?? 0.0).round(), // Convert to int after rounding
                (counts['R'] ?? 0.0).round(), // Convert to int after rounding
              ].reduce((a, b) => a > b ? a : b);
            });

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Year title
                Text(
                  year,
                  style: TextStyle(
                    fontSize: 24.0,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 5.0),
                // Month data
                ...months.entries.map((monthEntry) {
                  final month = monthEntry.key;
                  final monthName = arabicMonthNames[month] ?? month;
                  final counts = monthEntry.value;
                  final nCount = counts['N'] ?? 0;
                  final rCount = counts['R'] ?? 0;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0, bottom: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Month name
                        Text(
                          monthName,
                          style: TextStyle(
                            fontSize: 18.0,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        // New bar (only if nCount > 0)
                        if (nCount > 0)
                          Row(
                            children: [
                              SizedBox(
                                width: 70.0, // Reserve width for the label
                                child: Text(
                                  'حفظ جديد',
                                  style: TextStyle(fontSize: 14.0),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              Expanded(
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerRight,
                                  widthFactor: nCount / maxCount,
                                  child: Container(
                                    height: 10.0,
                                    decoration: BoxDecoration(
                                      color:  const Color.fromARGB(255, 28, 12, 172),
                                      borderRadius: BorderRadius.circular(5.0),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              SizedBox(
                                width: 70.0, // Reserve width for the number
                                child: Text(
                                  pagesToJiz2(nCount.round()),
                                  style: TextStyle(fontSize: 14.0),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 4.0),
                        // Revision bar (only if rCount > 0)
                        if (rCount > 0)
                          Row(
                            children: [
                              SizedBox(
                                width: 70.0, // Reserve width for the label
                                child: Text(
                                  'مراجعة',
                                  style: TextStyle(fontSize: 14.0),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              Expanded(
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerRight,
                                  widthFactor: rCount / maxCount,
                                  child: Container(
                                    height: 10.0,
                                    decoration: BoxDecoration(
                                      color: const Color.fromARGB(255, 57, 207, 132),
                                      borderRadius: BorderRadius.circular(5.0),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              SizedBox(
                                width: 70.0, // Reserve width for the number
                                child: Text(
                                  pagesToJiz2(rCount.round()),
                                  style: TextStyle(fontSize: 14.0),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 16.0),
              ],
            );
          }).toList(),
       


       
       
        ),
      ),
    ),
  );
}

String pagesToJiz2(int numberOfPages) {
  final result = numberOfPages ~/ 20; // Calculate the number of full Juz
  final remainder = numberOfPages % 20; // Calculate remaining pages

  // Determine unit for the full Juz part
  String unit = '';
  if (result == 1) {
    unit = 'جزء';
  } else if (result == 2) {
    unit = 'جزئين';
  } else if (result < 11) {
    unit = 'أجزاء';
  } else if (result >= 11) {
    unit = 'جزء';
  }

  // Determine prefix for the remaining pages
  String prefix = '';
  if (remainder == 1) {
    prefix = 'صفحة';
  } else if (remainder == 2) {
    prefix = 'صفحتين';
  } else if (remainder > 2 && remainder < 11) {
    prefix = 'صفحات';
  } else if (remainder > 10) {
    prefix = 'صفحة'; // Prefix for numbers > 10
  }

  final conjunction = (result > 0 && remainder > 0) ? 'و' : '';

  // Format the full Juz part
  String resultString;
  if (result == 1 || result == 2) {
    resultString = unit;
  } else {
    resultString = result == 0 ? '' : '$result $unit';
  }

  // Format the remaining pages part
  String remainderString;
  if (remainder == 1 || remainder == 2) {
    remainderString = prefix;
  } else {
    remainderString = remainder == 0 ? '' : '$remainder $prefix';
  }

  // Combine the full Juz part and the remaining pages part
  return remainder == 0 ? resultString : '$resultString $conjunction $remainderString';
}

const Map<String, String> arabicMonthNames = {
  "01": "كانون الثاني",
  "02": "شباط",
  "03": "آذار",
  "04": "نيسان",
  "05": "أيار",
  "06": "حزيران",
  "07": "تموز",
  "08": "آب",
  "09": "أيلول",
  "10": "تشرين الأول",
  "11": "تشرين الثاني",
  "12": "كانون الأول",
};
Map<String, Map<String, Map<String, double>>> getGroupedCounts(Map<String, dynamic> studentParts) {
  final Map<String, Map<String, Map<String, double>>> groupedCounts = {};
  studentParts.forEach((partId, partData) {

    if (partData['pages'] != null) {
      partData['pages'].forEach((pageId, pageData) {

        if (partId == "AMMA" || partId == "TABARAK") {
          List<String> items = partId == "AMMA" ? AMMAItem().items : TABARAKItem().items;
          for (String item in items) {
            List<String> parts = item.split('-');
            String souratname = parts[0];
            int numOfAyahs = int.parse(parts[1]);

            if (pageId == souratname && (int.parse(pageData['toAya'].toString()) == numOfAyahs)) {

              if (pageData['studyHistory'] != null) {
                final entries = pageData['studyHistory'] is List
                    ? List<String>.from(pageData['studyHistory'])
                    : pageData['studyHistory'] is String
                        ? pageData['studyHistory'].split(',')
                        : [];
                for (var entry in entries) {
                  final matches = RegExp(r'^(N|R)-(\d{4})-(\d{2})-(\d{2})$').allMatches(entry);

                  for (var match in matches) {

                    final type = match.group(1)!;
                    final year = match.group(2)!;
                    final month = match.group(3)!;

                    groupedCounts.putIfAbsent(year, () => {});
                    groupedCounts[year]!.putIfAbsent(month, () => {'N': 0.0, 'R': 0.0});
                    groupedCounts[year]![month]![type] =
                        (groupedCounts[year]![month]![type] ?? 0.0) + double.parse(pageData['pagenumber']);

                  }
                }
              }
            }
          }
        } else {
          if (pageData['studyHistory'] != null) {
            final entries = pageData['studyHistory'] is List
                ? List<String>.from(pageData['studyHistory'])
                : pageData['studyHistory'] is String
                    ? pageData['studyHistory'].split(',')
                    : [];
            for (var entry in entries) {
              final matches = RegExp(r'^(N|R)-(\d{4})-(\d{2})-(\d{2})$').allMatches(entry);
              for (var match in matches) {
                final type = match.group(1)!;
                final year = match.group(2)!;
                final month = match.group(3)!;
                groupedCounts.putIfAbsent(year, () => {});
                groupedCounts[year]!.putIfAbsent(month, () => {'N': 0.0, 'R': 0.0});
                groupedCounts[year]![month]![type] = groupedCounts[year]![month]![type]! + 1.0;
              }
            }
          }
        }
      });
    }
  });
  final sortedGroupedCounts = Map.fromEntries(
    groupedCounts.entries.toList()
      ..sort((a, b) {
        final aYear = int.parse(a.key);
        final bYear = int.parse(b.key);
        if (aYear != bYear) {
          return bYear.compareTo(aYear);
        } else {
          final sortedMonthsA = a.value.keys.toList()
            ..sort((aMonth, bMonth) => int.parse(bMonth).compareTo(int.parse(aMonth)));
          final sortedMonthsB = b.value.keys.toList()
            ..sort((aMonth, bMonth) => int.parse(bMonth).compareTo(int.parse(aMonth)));
          final monthA = sortedMonthsA.first;
          final monthB = sortedMonthsB.first;
          return int.parse(monthB).compareTo(int.parse(monthA));
        }
      }),
  );

  return sortedGroupedCounts;
}

//ٍ end grade history


//ٍ grade timeline
  Widget buildStudytimelineDisplay(Map<String, dynamic> studentParts, String branch, String section, String studentID,
            context,  teacherName, studentName, String userType) {
  if (studentParts.isEmpty) {
    return Column(
      children: [
        Text(
          'لا توجد بيانات متاحة',
          style: TextStyle(fontSize: 16.0, color: Colors.black),
          textDirection: TextDirection.rtl,
        ),
      ],
    );
  }

  AMMAItem ammaItem = AMMAItem();
  TABARAKItem tabarakItem = TABARAKItem();

  List<Map<String, dynamic>> rowData = [];

  studentParts.forEach((partKey, partValue) {
    var partID = partValue['partID'].toString();
    bool isAmmaOrTabarak = partID == "AMMA" || partID == "TABARAK";

    if (partID == "AMMA") partID = "عم";
    if (partID == "TABARAK") partID = "تبارك";

    var pages = partValue['pages'] as Map<String, dynamic>;

    pages.forEach((pageKey, pageValue) {
      var pageNumber = isAmmaOrTabarak ? pageKey : (pageValue['pagenumber'] ?? pageKey).toString();
      var toAya = int.tryParse(pageValue['toAya']?.toString() ?? '') ?? -1;
      var pageCount = pageValue['pagenumber']?.toString() ?? '';
      var studyHistoryRaw = pageValue['studyHistory'];

      if (isAmmaOrTabarak) {
        List<String> items = partID == "عم" ? ammaItem.items : tabarakItem.items;
        bool isMaxAya = items.any((item) {
          var parts = item.split('-');
          return parts.length > 1 && parts[1] == toAya.toString() && parts[0] == pageNumber;
        });
        if (!isMaxAya) return;
      }

      List<String> studyHistory = [];
      if (studyHistoryRaw is String) {
      studyHistory = studyHistoryRaw.split(',').map((item) => item.trim()).toList();
        } else if (studyHistoryRaw is List) {
        studyHistory = List<String>.from(studyHistoryRaw);
      }

      for (var study in studyHistory) {
        String studyDate = study.replaceAll(RegExp(r'^[NR]-'), '');
        Color textColor = study.startsWith("N-")
            ? const Color.fromARGB(255, 28, 12, 172)
            : const Color.fromARGB(255, 57, 207, 132);

        rowData.add({
          'partID': partID,
          'pageNumber': pageNumber,
          'studyDate': studyDate,
          'textColor': textColor,
          'pageCount' : pageCount,
        });
      }
    });
  });

  rowData.sort((a, b) => b['studyDate'].compareTo(a['studyDate']));


  void onDelete(Map<String, dynamic> data, BuildContext context, String teacherName, String studentName) async {
    String status = data['textColor'] == const Color.fromARGB(255, 28, 12, 172) ? "New" : "Revision";

    // Afficher la boîte de dialogue de confirmation
  bool? confirmDelete = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text("تأكيد الحذف"),
          content: const Text("هل أنت متأكد أنك تريد حذف هذه الصفحة؟ لا يمكن التراجع عن هذا الإجراء."),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false), // Cancel
              child: const Text("إلغاء"),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true), // Confirm
              child: const Text("حذف", style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );


    if (confirmDelete == true) {
    
      await detetePage(
        branch,
        section,
        studentID,
        data['partID'] == "عم" ? "AMMA" : data['partID'] == "تبارك" ? "TABARAK" : data['partID'],
        data['pageNumber'],
        status,
        data['studyDate'],
        data['pageCount'],
        context,
        teacherName,
        studentName,
        "teacher",
      );
  
    }
  }
  List<TableRow> rows = rowData.map((data) {
    return TableRow(
      children: [
        // If the user is a teacher, we show the delete button in the first column
        if (userType == "teacher")
          _buildCenteredCell(
            IconButton(
              icon: Icon(Icons.delete, color: Colors.red),
              onPressed: () => onDelete(data, context, teacherName, studentName),
            ),
          ),
        // The rest of the columns will always be displayed for both teachers and non-teachers
        _buildCenteredCell(Text(data['partID'], style: TextStyle(color: data['textColor']))),
        _buildCenteredCell(Text(data['pageNumber'], style: TextStyle(color: data['textColor']))),
        _buildCenteredCell(Text(data['studyDate'], style: TextStyle(color: data['textColor']))),
      ],
    );
  }).toList();


  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          buildLegendItem(const Color.fromARGB(255, 28, 12, 172), 'جديد'),
          SizedBox(width: 10),
          buildLegendItem(const Color.fromARGB(255, 57, 207, 132), 'مراجعة'),
        ],
      ),
      SizedBox(height: 10),
      Table(
        border: TableBorder.all(color: Colors.black),
        columnWidths: userType == "teacher"
          ? {
              0: FixedColumnWidth(40.0),
              1: FlexColumnWidth(),
              2: FlexColumnWidth(),
              3: FlexColumnWidth(),
            }
          : {
              0: FlexColumnWidth(), // This column will be removed from the UI for non-teachers
              1: FlexColumnWidth(),
              2: FlexColumnWidth(),
            },
        children: [
          TableRow(
            decoration: BoxDecoration(color: Colors.grey[300]),
            children: [
              if (userType == "teacher") 
              _buildCenteredCell(SizedBox()),
              _buildCenteredCell(Text('الجزء', style: TextStyle(fontWeight: FontWeight.bold))),
              _buildCenteredCell(Text('الصفحة', style: TextStyle(fontWeight: FontWeight.bold))),
              _buildCenteredCell(Text('التاريخ', style: TextStyle(fontWeight: FontWeight.bold))),
            ],
          ),
          ...rows, // Populate rows dynamically (make sure rows match column count)
        ],
      )

    ],
  );
}

  Widget buildLegendItem(Color color, String label) {
  return Row(
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
      ),
      SizedBox(width: 5),
      Text(label, style: TextStyle(fontSize: 14)),
    ],
  );
}
  Widget _buildCenteredCell(Widget child) {
  return TableCell(
    verticalAlignment: TableCellVerticalAlignment.middle,
    child: Padding(
      padding: EdgeInsets.all(0.0),
      child: Center(child: child),
    ),
  );
}

  Future<void> detetePage(String branch, String section,  String studentID, String partID, String pageID, String status, String date, String pageCount, BuildContext context, String teacherName, String studentName, String userType) async{

  showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              CircularProgressIndicator(),
              SizedBox(height: 10),
              Text("جارٍ الحذف..."),
            ],
          ),
        );
      },
    );

  final firestore.FirebaseFirestore firestore1 = firestore.FirebaseFirestore.instance;

    // Reference the part document
    final partDocRef = firestore1
        .collection("branches")
        .doc(branch)
        .collection("sections")
        .doc(section)
        .collection("students")
        .doc(studentID)
        .collection("parts")
        .doc(partID);

    final pagesRef = partDocRef.collection("pages");
    // Format recap date
    final dateWithPrefix =  status == "New" ? "N-$date" : "R-$date";
    final recapDocRef = firestore1.collection("branches")
        .doc(branch).collection("sections").doc(section).collection("students").doc(studentID).collection("recap")
        .doc(date.split('-')[0]);

    final pageDocRef = pagesRef.doc(pageID);
      await updatepartsAndRecapafterdelete(
        pageDocRef: pageDocRef,
        recapDocRef: recapDocRef,
        selectedDate: date,
        dateWithPrefix: dateWithPrefix,
        pageCount : pageCount,
      );
      await refreshAndNavigate(
        context,
        section,
        teacherName,
        studentName,
        branch,
        userType,
        "middle",
    );


}
  
  Future<void> updatepartsAndRecapafterdelete({
  required firestore.DocumentReference pageDocRef,
  required firestore.DocumentReference recapDocRef,
  required String selectedDate,
  required String dateWithPrefix,
  required String pageCount,
}) async {

  final pageDoc = await pageDocRef.get();

  if (pageDoc.exists) {
    final data = pageDoc.data() as Map<String, dynamic>?; // Cast explicite à Map<String, dynamic>
    final studyHistory = List<String>.from(data?['studyHistory'] ?? []);

    // Vérifier si dateWithPrefix est présent dans studyHistory
    if (studyHistory.contains(dateWithPrefix)) {
      studyHistory.remove(dateWithPrefix); // Supprimer dateWithPrefix




      
      /*
      if (studyHistory.isEmpty) {
        await pageDocRef.delete(); // Supprimer le document si studyHistory est vide
      } else {
        await pageDocRef.update({'studyHistory': studyHistory}); // Mettre à jour studyHistory
      }
      */
       if (studyHistory.isEmpty) {
        await pageDocRef.delete(); // Supprimer le document si studyHistory est vide
      } else {
        // Extraire la dernière date sans le préfixe et mettre à jour lastData
        String? lastDate;
        if (studyHistory.isNotEmpty) {
          String lastEntry = studyHistory.last; // Dernier élément de la liste
          List<String> parts = lastEntry.split('-');
          if (parts.length > 1) {
            lastDate = parts.sublist(1).join('-'); // Supprime le premier élément (préfixe)
          }
        }

        final Map<String, dynamic> updateData = {'studyHistory': studyHistory};
        if (lastDate != null) {
          updateData['lastData'] = lastDate;
        }

        await pageDocRef.update(updateData);
      }









      // Mettre à jour le récapitulatif après suppression
      await updaterecapafterdelete(
        selectedDate,
        dateWithPrefix,
        recapDocRef,
        double.tryParse(pageCount) ?? 1,
      );

      showToast("تم حذف الصفحة بنجاح");
    } else {
      showToast("التاريخ غير موجود في السجل");
    }

  } else {
    showToast("المستند غير موجود");
  }
}
  
  Future<void> updaterecapafterdelete(
  String selectedDate,
  String dateWithPrefix,
  firestore.DocumentReference recapDocRef,
  double pageCount,
) async {
  try {
    final month = selectedDate.split('-')[1]; // Extract month
    final norr = dateWithPrefix.split('-')[0]; // Extract prefix (N or R)
    String lastRecap = "", newRecap = "";

    final recapSnapshot = await recapDocRef.get();

    if (!recapSnapshot.exists) {
          showToast("error 1");
          return;
    } else {
      final data = recapSnapshot.data() as Map<String, dynamic>;

      if (!data.containsKey(month)) {
         showToast("Error 2");
         return;
      } else {
        // Update the recap for the month
        lastRecap = data[month] as String;
        newRecap = updateRecapstringOneMonth(lastRecap, pageCount, norr, true);
        await recapDocRef.update({
          month: newRecap,
        });
      }
    }
  } catch (e) {
    showToast("خطأ في إزالة الملخص: $e");
  }
}
  String updateRecapstringOneMonth( String lastRecap, double pageCount, String norr, bool remove ) {

      final recapParts = lastRecap
        .split(",")
        .where((part) => part.isNotEmpty)
        .toList();

  final updatedRecap = <String>[];
  bool foundNorr = false;

  for (final part in recapParts) {
    final partComponents = part.split("-");
    if (partComponents.length != 2) continue;

    final prefix = partComponents[0];
    double value = double.tryParse(partComponents[1]) ?? 0.0;

    // Handle "N" and "R" prefixes
    if ((prefix == "N" || prefix == "R") && prefix == norr) {
      foundNorr = true;
      // Only modify "N" when remove is true
      if (remove) {
        value -= pageCount;
        value = value < 0 ? 0 : value; // Don't let the value go negative
      } else {
        value += pageCount;
      }
      updatedRecap.add("$prefix-$value");
    } 
    // If the part is "A" or "P", keep it unchanged
    else if (prefix == "A" || prefix == "P") {
      updatedRecap.add(part);
    } 
    // If it's neither "N", "R", "A", nor "P", simply keep the part unchanged
    else {
      updatedRecap.add(part);
    }
  }

  // If norr was not found and remove is false, add it with an initial value
  if (!foundNorr && norr != "NA" && !remove) {
    updatedRecap.add("$norr-$pageCount");
  }

  return updatedRecap.join(",");
}
  
  Future<void> refreshAndNavigate(
  BuildContext context,
  String section,
  String teacherName,
  String studentName,
  String branch,
  String userType,
  String ismodeButtonSelected,
) async {
  try {
    Student student ;
    if(userType == "student") {
    Map<String, dynamic> studentData = await downloadStudentDatabase(
      section: section,
      studentName: studentName,
    );
    
    student = Student.fromMap({
      'studentInfo': studentData['studentInfo'],
      'studentParts': studentData['studentParts'],
    });
      }
    
     else {
  Map<String, dynamic> teacherData = await downloadTeacherDatabase(
    section: section,
    teacherName: teacherName,
  );


  student = teacherData['studentsList'].firstWhere(
  (s) {
    return s.studentInfo['studentName'] == studentName;
  },
  orElse: () => Student(
    studentInfo: {
      'studentID': '',
      'studentName': '', 
      'birthday': '',
      'studentGender': '',
      'sectionName': section,
      'teacherName': teacherName,
      'studentPhone': '',

    },
    studentParts: {}, // You can add more default values here if needed
    studentAttendances: {},
    studentHomeworks: {},
    studentRecap: {},
  ), // Return a default student object if not found
);
}


    // Naviguer vers la page des notes
    Navigator.of(context).pop(); // Fermer le dialogue de chargement
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => GradesPage(
          studentName: studentName, // Depuis studentInfo
          branch: branch,
          student: student, // Objet entier de l'étudiant
          userType: userType,
          ismodeButtonSelected :  ismodeButtonSelected,
        ),
      ),
    );
  } catch (e) {
    Navigator.of(context).pop(); // Fermer le dialogue de chargement
    showToast("خطأ: $e");
  }
}


//ٍ end grade timeline

// Attendance recap
Future <void> updateAttendanceRecap(firestore.DocumentReference recapDocRef, int month, bool isPresent) async {
        firestore.DocumentSnapshot recapSnapshot = await recapDocRef.get();
        String monthString = month.toString().padLeft(2, '0');
        String aorp = isPresent ? "P" : "A";
        if (!recapSnapshot.exists) {
          // If the recap document for the year doesn't exist, create it with initial data
          await recapDocRef.set({
            monthString: "$aorp-1", // Use the month as the key and the prefixed value
          });
        } else {
          // If the recap document exists, read its data
          Map<String, dynamic> data = recapSnapshot.data() as Map<String, dynamic>;
          // Check if the month key exists in the data
          if (!data.containsKey(monthString)) {
            await recapDocRef.update({
              monthString: "$aorp-1", 
            });
          } else {
            String lastrecap = "${data[monthString]}";
            String newrecap =updatestringAttendanceRecap(lastrecap, aorp);
            await recapDocRef.update({
              monthString: newrecap, // Add the new month with the value
            });
          }
          
        }

}
String updatestringAttendanceRecap(String lastrecap, String aorp) {
  // Case 1: If lastrecap is empty, return "$aorp-1"
  if (lastrecap.isEmpty) {
    return "$aorp-1";
  }

  // Split the lastrecap into parts by commas
  List<String> parts = lastrecap.split(',');

  bool foundCategory = false;

  // Loop through the parts to find and update the corresponding category
  for (int i = 0; i < parts.length; i++) {
    List<String> partComponents = parts[i].split('-');
    
    // Ensure the part has two components (category and number)
    if (partComponents.length == 2) {
      String category = partComponents[0];
      double count = double.parse(partComponents[1]);      
      // If the category matches the aorp, increment the count
      if (category == aorp) {
        parts[i] = "$category-${count + 1}";
        foundCategory = true;
        break;
      }
    }
  }

  // If the category wasn't found, add it with "-1"
  if (!foundCategory) {
    parts.add("$aorp-1");
  }

  // Return the updated string, joining all parts back together with commas
  return parts.join(',');
}
// Helper function to convert month number to Arabic month name
String getMonthNameInArabic(String month) {
    month = month.padLeft(2, '0');
  switch (month) {
    case '01' :
      return 'كانون الثاني';
    case '02':
      return 'شباط';
    case '03':
      return 'آذار';
    case '04':
      return 'نيسان';
    case '05':
      return 'أيار';
    case '06':
      return 'حزيران';
    case '07':
      return 'تموز';
    case '08':
      return 'آب';
    case '09':
      return 'أيلول';
    case '10':
      return 'تشرين الأول';
    case '11':
      return 'تشرين الثاني';
    case '12':
      return 'كانون الأول';
    default:
      return '';
  }
}

// Helper function to get day name in Arabic
String getDayNameInArabic(String daymonth, String year) {
  // Ensure the monthDay format is correct (e.g., "5-8" becomes "2025-05-08")
  List<String> parts = daymonth.split('-');
  String formattedDay = parts[0].padLeft(2, '0'); // Ensure month has two digits
  String formattedMonth = parts[1].padLeft(2, '0'); // Ensure day has two digits

  // Create a properly formatted date string
  String formattedDate = "$year-$formattedMonth-$formattedDay";

  // Parse the formatted date
  DateTime date = DateTime.parse(formattedDate);

  // Return the day of the week in Arabic with the day number
  String dayName = '';
  switch (date.weekday) {
    case DateTime.monday:
      dayName = "الاثنين";
      break;
    case DateTime.tuesday:
      dayName = "الثلاثاء";
      break;
    case DateTime.wednesday:
      dayName = "الأربعاء";
      break;
    case DateTime.thursday:
      dayName = "الخميس";
      break;
    case DateTime.friday:
      dayName = "الجمعة";
      break;
    case DateTime.saturday:
      dayName = "السبت";
      break;
    case DateTime.sunday:
      dayName = "الأحد";
      break;
    default:
      return ''; // Default case for unexpected input
  }

  // Return the day name and the day number (e.g., "الاثنين 8")
  return "$dayName ${int.parse(formattedDay)}";
}
void showLoadingDialog(BuildContext context) {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return Dialog(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  CircularProgressIndicator(),
                  SizedBox(width: 20),
                  Text("جاري التحديث..."),
                ],
              ),
            ),
          );
        },
      );
  }
bool isBranchDropdownVisible(String selectedUserType) {
   return selectedUserType != 'مسؤول البيانات' &&
       selectedUserType != 'المدراء' &&
       selectedUserType != 'المشرفون';
 }
Future<List<String>> fetchSectionsData(String selectedBranch) async {
  List<String> fetchedSections = [];
  try {
    // Get the reference to the 'sections' collection for the selected branch
    firestore.QuerySnapshot sectionsSnapshot = await firestore.FirebaseFirestore.instance
        .collection('branches')
        .doc(selectedBranch)
        .collection('sections')
        .get();

    // Check if there are any sections under this branch
    if (sectionsSnapshot.docs.isNotEmpty) {
      // Iterate through the section documents and add the section names (document IDs)
      for (var sectionDoc in sectionsSnapshot.docs) {
        String sectionName = sectionDoc.id; // The document ID is the section name
        if (sectionName.isNotEmpty && !fetchedSections.contains(sectionName)) {
          fetchedSections.add(sectionName);
        }
      }
    } else {
      debugPrint('No sections found for the branch: $selectedBranch.');
    }
  } catch (e) {
    debugPrint('Error fetching sections: $e');
  }

  return fetchedSections;
}



    double calculateFontSize(BuildContext context, String text) {
    double maxFontSize = 25;
    double minFontSize = 14;
    double availableWidth = MediaQuery.of(context).size.width * 0.6;

    TextPainter painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: maxFontSize, fontWeight: FontWeight.bold),
      ),
      maxLines: 1,
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: availableWidth);

    if (painter.didExceedMaxLines) {
      while (painter.didExceedMaxLines && maxFontSize > minFontSize) {
        maxFontSize -= 1;
        painter.text = TextSpan(
          text: text,
          style: TextStyle(fontSize: maxFontSize, fontWeight: FontWeight.bold),
        );
        painter.layout(maxWidth: availableWidth);
      }
    }

    return maxFontSize;
  }
////////////////////////////////////////////////////////////////////////////////////////////////// download SQL database
/// Student

Future<Map<String, dynamic>> downloadStudentDatabase({
  required String section,
  required String studentName,
}) async {
  try {
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult == ConnectivityResult.none) {
      throw Exception("غير متصل بالانترنت");
    }
    if (!kIsWeb){
      await deleteLocalDatabase(); // Ensure this method is implemented elsewhere.
    }
    // Fetch Firestore data concurrently
    final queries = await Future.wait([
      firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(globalcurrentuserbranch)
          .collection('sections')
          .doc(section)
          .collection('students')
          .where('name', isEqualTo: studentName)
          .get(),
      firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(globalcurrentuserbranch)
          .collection('sections')
          .doc(section)
          .collection('teachers')
          .get(),
    ]);


    final studentSnapshot = queries[0];
    final teacherSnapshot = queries[1];

    final studentDoc = studentSnapshot.docs.first;
    final teacherDoc = teacherSnapshot.docs.isNotEmpty ? teacherSnapshot.docs.first : null;

    // Extract student info
    final studentInfo = {
      'studentID': studentDoc.id,
      'studentName': studentDoc['name'] ?? '',
      'birthday': studentDoc['birthday'] ?? '',
      'studentGender': studentDoc['gender'] ?? '',
      'sectionName': section,
      'teacherName': teacherDoc?['name'] ?? '',
      'studentPhone': studentDoc['phone'] ?? '',
    };

    // Insert student info into SQLite
     if (!kIsWeb){
    await sqlDatabaseHelper.insertStudent(studentInfo);
     }

    // Fetch and save parts and pages
    final partsData = await fetchAndSaveParts(
      branch: globalcurrentuserbranch,
      section: section,
      studentID: studentDoc.id,
      sqlDatabaseHelper: sqlDatabaseHelper,
    );

    // Fetch and save attendance
    final attendancesData = await fetchAndSaveAttendances(
      studentID: studentDoc.id,
      sectionName: section,
    );

    // homework
    studentHomeworks = await fetchAndSaveHomeworks(
              studentid: studentDoc.id,
              studentname: studentName,
              sectionName: section,
    );
 

    return {
      'studentInfo': studentInfo,
      'studentParts': partsData,
      'studentAttendances': attendancesData,
      'studentHomeworks' :studentHomeworks,
    };
    
  } catch (e) {
    showToast("خطأ في تحميل بيانات الطالب: $e");
    rethrow;
  }
}

Future<Map<String, dynamic>> fetchAndSaveParts({
  required String branch,
  required String section,
  required String studentID,
  required SQLDatabaseHelper sqlDatabaseHelper,
}) async {
  final partsSnapshot = await firestore.FirebaseFirestore.instance
      .collection('branches')
      .doc(branch)
      .collection('sections')
      .doc(section)
      .collection('students')
      .doc(studentID)
      .collection('parts')
      .get();

  final Map<String, dynamic> partsData = {};
  final List<Map<String, dynamic>> partDataBatch = [];
  final firestore.WriteBatch batch = firestore.FirebaseFirestore.instance.batch();

  // Optimized part fetch: Use a batched approach to get pages for all parts concurrently
  final partFetches = partsSnapshot.docs.map((partDoc) async {
    final partData = {'partID': partDoc.id, 'studentID': studentID};
    partDataBatch.add(partData);

    // Batch fetch all pages for this part concurrently
    final pagesData = await fetchPagesForPart(
      branch: branch,
      section: section,
      studentDocId: studentID,
      partDocId: partDoc.id,
      sqlDatabaseHelper: sqlDatabaseHelper,
    );

    partsData[partDoc.id] = {
      'partID': partDoc.id,
      'pages': pagesData,
    };
  });

  // Wait for all part fetches to complete concurrently
  await Future.wait(partFetches);

  // Use a single SQLite transaction for bulk inserts
   if (!kIsWeb){
  await sqlDatabaseHelper.insertPartsBulk(partDataBatch);
   }
  // Commit Firestore batch writes in one go
  await batch.commit();

  return partsData;
}

Future<Map<String, dynamic>> fetchPagesForPart({
  required String branch,
  required String section,
  required String studentDocId,
  required String partDocId,
  required SQLDatabaseHelper sqlDatabaseHelper,
}) async {
  final pagesSnapshot = await firestore.FirebaseFirestore.instance
      .collection('branches')
      .doc(branch)
      .collection('sections')
      .doc(section)
      .collection('students')
      .doc(studentDocId)
      .collection('parts')
      .doc(partDocId)
      .collection('pages')
      .get();

  final Map<String, dynamic> pagesData = {};
  final List<Map<String, dynamic>> pageDataBatch = [];

  // Fetch and process pages in parallel
  final pageFetches = pagesSnapshot.docs.map((pageDoc) async {
    final pageData = pageDoc.data();
    final pageDataToSave = {
      'pageID': pageDoc.id,
      'partID': partDocId,
      'studentID': studentDocId,
      'lastData': pageData['lastData'],
      'studyHistory': pageData['studyHistory']?.join(","),
      'toAya': pageData['toAya'],
      'pagenumber': pageData['pagenumber'],
    };

    pageDataBatch.add(pageDataToSave);

    pagesData[pageDoc.id] = {
      'lastData': pageData['lastData'],
      'studyHistory': pageData['studyHistory'] ?? [],
      'pagenumber': pageData['pagenumber'],
      'toAya': pageData['toAya'],
    };
  });

  // Run all page fetches concurrently (parallel execution)
  await Future.wait(pageFetches);

  // Batch insert all page data into SQLite (insert in bulk to optimize DB writes)
   if (!kIsWeb){
  await sqlDatabaseHelper.insertPagesBulk(pageDataBatch);
   }

  return pagesData;
}

Future<Map<String, dynamic>> fetchAndSaveHomeworks({
  required String studentname,
  required String studentid,
  required String sectionName,
}) async {
  final Map<String, dynamic> studentHomeworksMap = {};

  // Reference to the specific student's homework in the Realtime Database
  final studentHomeworkRef = realtimedatabase.FirebaseDatabase.instance.ref()
      .child('homeworks')
      .child('branches')
      .child(globalcurrentuserbranch) // Ensure `globalcurrentuserbranch` is defined
      .child('sections')
      .child(sectionName)
      .child('students')
      .child(studentid)
      .child(studentname);

  // Fetch homework data from the Realtime Database
  final realtimedatabase.DataSnapshot studentHomeworkSnapshot = await studentHomeworkRef.get();
   if (!kIsWeb){
    await sqlDatabaseHelper.clearAllHomeworks(studentid); // This should be implemented in your database helper
   }
  if (studentHomeworkSnapshot.exists) {
    final studentHomeworks = studentHomeworkSnapshot.value;
    
    if (studentHomeworks is Map) {
      // Iterate over each date in the homework data
      for (final dateEntry in studentHomeworks.entries) {
        final String date = dateEntry.key?.toString() ?? ''; // Date string (e.g., '2025-01-06')
        if (date.isEmpty) continue; // Skip if date is invalid

        final dynamic homeworksForDate = dateEntry.value;
        if (homeworksForDate == null) continue; // Skip if the value is null
        
        if (homeworksForDate is List) {
          // Handle list of homeworks for the specific date
          for (int i = 0; i < homeworksForDate.length; i++) {
            final homeworkText = homeworksForDate[i]?.toString() ?? '';
            if (homeworkText.isEmpty) continue; // Skip null or empty homework entries

            final String homeworkID = '$date-$i-$studentid'; // Unique homework ID
            final Map<String, dynamic> homeworkData = {
              'homeworkID': homeworkID,
              'studentID': studentid,
              'date': date,
              'homeworkText': homeworkText,
            };
            // Save to SQLite


             if (!kIsWeb){
              await sqlDatabaseHelper.insertHomework(homeworkData);
             }
            // Ensure the date entry exists in the map
            studentHomeworksMap.putIfAbsent(date, () => {
              'date': date,
              'homeworks': <String, Map<String, dynamic>>{},
            });

            // Add homework to the corresponding date in the map
            studentHomeworksMap[date]['homeworks'][homeworkID] = {
              'homeworkID': homeworkID,
              'homeworkText': homeworkText,
            };
          }
        } else if (homeworksForDate is Map) {
          // Handle map of homeworks for the specific date
          for (final homeworkEntry in homeworksForDate.entries) {
            final String homeworkID = homeworkEntry.key?.toString() ?? ''; // Unique homework ID
            final homeworkText = homeworkEntry.value?.toString() ?? '';
            if (homeworkText.isEmpty || homeworkID.isEmpty) continue; // Skip invalid entries

            final Map<String, dynamic> homeworkData = {
              'homeworkID': homeworkID,
              'studentID': studentid,
              'date': date,
              'homeworkText': homeworkText,
            };

            // Save to SQLite
             if (!kIsWeb){
            await sqlDatabaseHelper.insertHomework(homeworkData);
             }
            // Ensure the date entry exists in the map
            studentHomeworksMap.putIfAbsent(date, () => {
              'date': date,
              'homeworks': <String, Map<String, dynamic>>{},
            });

            // Add homework to the corresponding date in the map
            studentHomeworksMap[date]['homeworks'][homeworkID] = {
              'homeworkID': homeworkID,
              'homeworkText': homeworkText,
            };
          }
        }
      }
    }
  }

  // Sort the map by date keys in reverse order (most recent first)
  final sortedStudentHomeworksMap = Map.fromEntries(
    studentHomeworksMap.entries.toList()
      ..sort((a, b) {
        final dateA = DateTime.tryParse(a.key) ?? DateTime(1970); // Default to epoch for invalid dates
        final dateB = DateTime.tryParse(b.key) ?? DateTime(1970);
        return dateB.compareTo(dateA); // Reverse sorting: recent dates first
      }),
  );
  return sortedStudentHomeworksMap;
}

Future<Map<String, dynamic>> fetchAndSaveRecap({
  required String studentname,
  required String studentid,
  required String sectionName,
  required String branch,
}) async {
  final Map<String, Map<String, dynamic>> recapData = {};

  // Reference to the student's attendance in Firestore
  final firestore1 = firestore.FirebaseFirestore.instance;
  final studentRecapRef = firestore1
      .collection('branches')
      .doc(branch)
      .collection('sections')
      .doc(sectionName)
      .collection('students')
      .doc(studentid)
      .collection('recap'); // Attendance collection

  final recapSnapshots = await studentRecapRef.get();

  for (final doc in recapSnapshots.docs) {
    final year = doc.id; // Document ID (e.g., "2025")
    final recapMap = doc.data(); // Recap fields (e.g., {"01": "P-1,A-1,N-50"})
    // Initialize year map if not already present
    final Map<String, dynamic> recapsForYear = recapData.putIfAbsent(year, () => {});

    recapMap.forEach((month, recaptext) async {
  
      final recapID = '$year-$month'; // Unique attendance ID

      final recapDataEntry = {
        'recapID': "$recapID-$studentid",
        'studentID': studentid,
        'date': recapID,
        'recapText': recaptext,
      };
      // Save to SQLite
       if (!kIsWeb){
        await sqlDatabaseHelper.insertRecap(recapDataEntry);
      }

      // Add to the local map
      recapsForYear[month] = recaptext;
    });
  }


  return recapData;

}
/*
Future<Map<String, dynamic>> fetchAndSaveAttendances({
  required String studentID,
  required String sectionName,
}) async {
  final Map<String, Map<String, dynamic>> attendanceData = {};

  // Reference to the student's attendance in Firestore
  final firestore1 = firestore.FirebaseFirestore.instance;
  final studentAttendanceRef = firestore1
      .collection('branches')
      .doc(globalcurrentuserbranch) // Ensure `globalcurrentuserbranch` is defined
      .collection('sections')
      .doc(sectionName)
      .collection('students')
      .doc(studentID)
      .collection('attendance'); // Attendance collection

  final attendanceSnapshots = await studentAttendanceRef.get();

  for (final doc in attendanceSnapshots.docs) {
    final year = doc.id; // Document ID (e.g., "2025")
    final attendanceMap = doc.data(); // Attendance fields (e.g., {"1-1": true})

    // Initialize year map if not already present
    final Map<String, dynamic> attendancesForYear =  attendanceData.putIfAbsent(year, () => {});

    attendanceMap.forEach((date, isPresent) async {
      final attendanceID = '$year-$date'; // Unique attendance ID

      final attendanceDataEntry = {
        'attendanceID': "$attendanceID-$studentID",
        'studentID': studentID,
        'date': attendanceID,
        'attendanceText': isPresent.toString(),
      };
    

      // Save to SQLite
       if (!kIsWeb){
      await sqlDatabaseHelper.insertAttendance(attendanceDataEntry);
      }
      // Add to the local map
      attendancesForYear[date] = isPresent;
    });
  }

  return attendanceData;
}
*/
Future<Map<String, dynamic>> fetchAndSaveAttendances({
  required String studentID,
  required String sectionName,
}) async {
  final Map<String, Map<String, dynamic>> attendanceData = {};

  final firestore1 = firestore.FirebaseFirestore.instance;
  final studentAttendanceRef = firestore1
      .collection('branches')
      .doc(globalcurrentuserbranch)
      .collection('sections')
      .doc(sectionName)
      .collection('students')
      .doc(studentID)
      .collection('attendance');

  final attendanceSnapshots = await studentAttendanceRef.get();

  if (attendanceSnapshots.docs.isEmpty) return attendanceData;

  final List<Map<String, dynamic>> attendanceBatch = [];

  for (final doc in attendanceSnapshots.docs) {
    final year = doc.id;
    final attendanceMap = doc.data();

    final Map<String, dynamic> attendancesForYear = 
        attendanceData.putIfAbsent(year, () => {});

    attendanceMap.forEach((date, isPresent) {
      final attendanceID = '$year-$date';

      attendanceBatch.add({
        'attendanceID': "$attendanceID-$studentID",
        'studentID': studentID,
        'date': attendanceID,
        'attendanceText': isPresent.toString(),
      });

      attendancesForYear[date] = isPresent;
    });
  }

  if (!kIsWeb && attendanceBatch.isNotEmpty) {
    await sqlDatabaseHelper.insertAttendanceBulk(attendanceBatch);
  }

  return attendanceData;
}

// Teacher

Future<Map<String, dynamic>> downloadTeacherDatabase({ required String section, required String teacherName}) async {
  try {
    // Check internet connectivity
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult == ConnectivityResult.none) {
      throw Exception("No internet connection.");
    }
    final startTime = DateTime.now();

    // Clear the local database
    if (!kIsWeb){
      await deleteLocalDatabase();
    }

    // Fetch data from Firestore in parallel
    final queries = await Future.wait([
      firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(globalcurrentuserbranch)
          .collection('sections')
          .doc(section)
          .collection('teachers')
          .where('name', isEqualTo: teacherName)
          .get(),
      firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(globalcurrentuserbranch)
          .collection('sections')
          .doc(section)
          .get(),
      firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(globalcurrentuserbranch)
          .collection('sections')
          .doc(section)
          .collection('students')
          .get(),
    ]);

    // Extract snapshots
    final teacherSnapshot = queries[0] as firestore.QuerySnapshot;
    final studentsSnapshot = queries[2] as firestore.QuerySnapshot;

    // Validate teacher data
    if (teacherSnapshot.docs.isEmpty) {
      throw Exception("Teacher not found in Firestore.");
    }
    final teacherDoc = teacherSnapshot.docs.first;

    // Build teacher info
    final teacherInfo = {
      'teacherID': teacherDoc.id,
      'teacherName': teacherDoc['name'] ?? '',
      'teacherGender': teacherDoc['gender'] ?? '',
      'sectionName': section,
    };

    // Build section info
    final sectionInfo = {
      'sectionName': section,
      'teacherName': teacherDoc['name'].toString(),
      'teacherGender': teacherDoc['gender'].toString(),
      'supervisorID': "sup", // Modify if necessary
    };

    // Batch insert section info into SQLite
     if (!kIsWeb){
       await sqlDatabaseHelper.insertSection(sectionInfo);
     }
    // Process student data in parallel
    final studentsData = await Future.wait(studentsSnapshot.docs.map((studentDoc) async {
            final studentInfo = {
              'studentID': studentDoc.id,
              'studentName': studentDoc['name'] ?? '',
              'birthday': studentDoc['birthday'] ?? '',
              'studentGender': studentDoc['gender'] ?? '',
              'sectionName': section,
              'teacherName': teacherName,
              'studentPhone': studentDoc['phone'] ?? '',
            };
            log(studentInfo.toString());

            // Fetch parts data for each student
            final partsData = await fetchAndSaveParts(
              branch: globalcurrentuserbranch,
              section: section,
              studentID: studentDoc.id,
              sqlDatabaseHelper: sqlDatabaseHelper
            );
            // Fetch homeworks data for each student
            final studentHomeworks = await fetchAndSaveHomeworks
                (studentname: studentDoc['name'] , 
                  studentid: studentDoc.id,
                  sectionName: section);

    

            // Fetch attendance data for each student

            final studentAttendances = await fetchAndSaveAttendances
                (studentID: studentDoc.id, 
                  sectionName: section);
   
            return Student(
              studentInfo: studentInfo,
              studentParts: partsData,
              studentAttendances: studentAttendances,
              studentHomeworks: studentHomeworks,
              studentRecap: {},

            );
    }).toList());

    // Extract student names and batch insert into SQLite
    final studentNames = studentsData.map<String>((s) => s.studentInfo['studentName']).toList();

    if (!kIsWeb){
        await sqlDatabaseHelper.batchInsertStudents(studentsData.map((s) => s.studentInfo).toList());
    }
 
    // Return the necessary data
    final endTime = DateTime.now();
    final executionTime = endTime.difference(startTime);
    showToast("تم تحديث البيانات في: ${executionTime.inSeconds} ثانية");

    return {
      'teacherInfo': teacherInfo,
      'studentsNames': studentNames,
      'studentsList': studentsData,
    };
  } catch (e) {
    showToast("خطأ في تحميل البيانات : $e");
    rethrow;
  }
}

// Supervisor

Future<Map<String, dynamic>> downloadSupervisorDatabase() async {
  try {
    // Step 1: Check internet connectivity / clear last database
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult == ConnectivityResult.none) {
      throw Exception("No internet connection.");
    }
    if(!kIsWeb) {
      await deleteLocalDatabase();
    }
  
    // Step 2 : Fetch supervisor and section data in parallel
    final queries = await Future.wait([
      firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(globalcurrentuserbranch)
          .collection('supervisors')
          .get(),
      firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(globalcurrentuserbranch)
          .collection('sections')
          .get(),
    ]);
    final supervisorSnapshot = queries[0] as firestore.QuerySnapshot;
    final sectionsSnapshot = queries[1] as firestore.QuerySnapshot;
    if (supervisorSnapshot.docs.isEmpty) {
      throw Exception("Supervisor not found in Firestore.");
    }
    final supervisorDoc = supervisorSnapshot.docs.first;
    final supervisorInfo = {             
      'supervisorID': supervisorDoc.id,
      'supervisorName': supervisorDoc['name'] ?? '',
      'branchName' : globalcurrentuserbranch,
      'directorID': globalcurrentuserbranch, 
    };
    // step 3 Insert supervisor data into SQLite
    if (!kIsWeb){
    await sqlDatabaseHelper.insertSupervisor(supervisorInfo);
    }
    // Step 4: Fetch teachers and students for all sections in parallel
    final sectionFetches = sectionsSnapshot.docs.map((sectionDoc) async {
      final sectionName = sectionDoc.id;

      // Fetch teachers and students concurrently
      final teacherFetch = firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(globalcurrentuserbranch)
          .collection('sections')
          .doc(sectionName)
          .collection('teachers')
          .get();

      final studentFetch = firestore.FirebaseFirestore.instance
          .collection('branches')
          .doc(globalcurrentuserbranch)
          .collection('sections')
          .doc(sectionName)
          .collection('students')
          .get();

      final queries = await Future.wait([teacherFetch, studentFetch]);

      final teachersSnapshot = queries[0] as firestore.QuerySnapshot;
      final studentsSnapshot = queries[1] as firestore.QuerySnapshot;

      // Map teachers to a list
      final teachers = teachersSnapshot.docs.map((teacherDoc) {
        return {
          'teacherID': teacherDoc.id,
          'teacherName': teacherDoc['name'] ?? 'unknown',
          'teacherGender': teacherDoc['gender'] ?? 'unknown',
          'sectionName': sectionName,

        };
      }).toList();

      // Map students to a list
      final students = studentsSnapshot.docs.map((studentDoc) {
        return {
          'studentID': studentDoc.id,
          'studentName': studentDoc['name'] ?? '',
          'birthday': studentDoc['birthday'] ?? '',
          'studentGender': studentDoc['gender'] ?? '',
          'sectionName': sectionName,
          'teacherName': 'unknown', // Placeholder for now
          'studentPhone': studentDoc['phone'] ?? '',
        };
      }).toList();

      // Assign teacherName to students
      for (var student in students) {
        if (teachers.isNotEmpty) {
          // If there are multiple teachers, assign based on your specific criteria
          student['teacherName'] = teachers.first['teacherName'] ?? 'unknown';
        }
      }

      return {
        'sectionName': sectionName,
        'teachers': teachers,
        'students': students,
      };
    }).toList();

    final sectionData = await Future.wait(sectionFetches);

    // Step 5: Prepare data for batch insertion
    final sectionInfoBatch = <Map<String, dynamic>>[];
    final studentInfoBatch = <Map<String, dynamic>>[];
    final recapDataBatch = <Map<String, dynamic>>[];

    List<Teacher> teacherList = [];
  
    // Step 6: Process sections, teachers, students, and recap in parallel

    final sectionProcessing = sectionData.map((section) async {
      final sectionName = section['sectionName'] as String;
      final teachers = section['teachers'] as List<dynamic>;
      final students = section['students'] as List<dynamic>;
      // For each teacher, process their students and parts
        sectionInfoBatch.add({
          'sectionName': sectionName,
          'teacherName': teachers[0]['teacherName'],
          'teacherGender': teachers[0]['teacherGender'],
          'supervisorID': supervisorDoc.id,
        });

        List<String> studentNames = [];
        List<Student> studentsList = [];

        // Parallel fetching of student parts and data
        final studentFetches = students.map((student) async {
           
          if (student != null && student.isNotEmpty) {
              studentInfoBatch.add({
                'studentID': student['studentID'],
                'studentName': student['studentName'],
                'birthday': student['birthday'],
                'studentGender': student['studentGender'],
                'sectionName': sectionName,
                'teacherName': teachers[0]['teacherName'],
                'studentPhone': student['studentPhone'],
              });

            // Fetch and save parts for the student concurrently
            final recapData = await fetchAndSaveRecap(
                studentid: student['studentID'],
                studentname: student['studentName'],
                sectionName: sectionName,
                branch: globalcurrentuserbranch,
              );
            // Create a Student object and add to the studentsList
            studentsList.add(
              Student(
              studentInfo: student,
              studentParts: {},
              studentAttendances: {},
              studentHomeworks :{},
              studentRecap : recapData,
            ));
            studentNames.add(student['studentName']);
          }
          
        });

        // Run all student fetches concurrently for the current teacher
        await Future.wait(studentFetches);
        teacherList.add(Teacher(
          teacherInfo: teachers[0],
          studentsNames: List<String>.from(studentNames),
          studentsList: studentsList,
        ));
      
    }).toList();

    // Run all section processing concurrently
    await Future.wait(sectionProcessing);

    // Step 7: Perform batch inserts
    if (!kIsWeb){
    await Future.wait([
      sqlDatabaseHelper.batchInsertSections(sectionInfoBatch),
      sqlDatabaseHelper.batchInsertStudents(studentInfoBatch),
      sqlDatabaseHelper.batchInsertRecap(recapDataBatch),
    ]);
    }

    // Return the supervisor information with the teachers list
    return {
      'teachersList': teacherList,
      'supervisorInfo': supervisorInfo,
    };
  } catch (e) {
showToast("خطأ في تحميل البيانات : $e");

    rethrow;
  }
}

// Director
// BU

Future<Director> downloadDirectorDatabase() async {

  try {
    // Step 1: Check internet connectivity and clear local database if necessary
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult == ConnectivityResult.none) {
      throw Exception("No internet connection.");
    }
    
    if (!kIsWeb) {
      await deleteLocalDatabase();
    }

    // Step 2: Fetch directors and branches data in parallel
    final queries = await Future.wait([
      firestore.FirebaseFirestore.instance.collection('directors').get(),
      firestore.FirebaseFirestore.instance.collection('branches').get(),
    ]);

    final directorsSnapshot = queries[0] as firestore.QuerySnapshot;
    final branchesSnapshot = queries[1] as firestore.QuerySnapshot;

    if (directorsSnapshot.docs.isEmpty) {
      throw Exception("No directors found.");
    }

    if (branchesSnapshot.docs.isEmpty) {
      throw Exception("No branches found in Firestore.");
    }

    // Select the first director (modify if multiple directors need to be processed)
    final director = directorsSnapshot.docs.first;
    final directorInfo = {
      'directorID': director.id,
      'directorName': director['name'],
    };

    if (!kIsWeb) {
      await sqlDatabaseHelper.insertDirector(directorInfo);
    }

    List<Supervisor> supervisorsList = [];
    final supervisorInfoBatch = <Map<String, dynamic>>[];
    final sectionInfoBatch = <Map<String, dynamic>>[];
    final studentInfoBatch = <Map<String, dynamic>>[];
    final teacherInfoBatch = <Map<String, dynamic>>[];
    final recapDataBatch = <Map<String, dynamic>>[];

    // Step 3: Process all branches concurrently
    final branchTasks = branchesSnapshot.docs.map((branchDoc) async {
      final branchName = branchDoc.id;
      // Fetch supervisors and sections in parallel for the branch
      final queries = await Future.wait([
        firestore.FirebaseFirestore.instance
            .collection('branches')
            .doc(branchName)
            .collection('supervisors')
            .get(),
        firestore.FirebaseFirestore.instance
            .collection('branches')
            .doc(branchName)
            .collection('sections')
            .get(),
      ]);

      final supervisorSnapshot = queries[0] as firestore.QuerySnapshot;
      final sectionSnapshot = queries[1] as firestore.QuerySnapshot;

      if (supervisorSnapshot.docs.isEmpty || sectionSnapshot.docs.isEmpty) return;

      List<Teacher> teacherList = [];

      // Process all supervisors in parallel
      bool firstSupervisorDone = false;

final supervisorTasks = supervisorSnapshot.docs.map((supervisorDoc) async {
  final supervisorID = supervisorDoc.id;
  final supervisorName = supervisorDoc['name'] ?? '';

  supervisorInfoBatch.add({
    'supervisorID': supervisorID,
    'supervisorName': supervisorName,
    'branchName': branchName,
    'directorID': director.id,
  });

  List<Teacher> teacherList = [];

  if (!firstSupervisorDone) {
    // ✅ Ne traiter les sections, enseignants et étudiants qu’une seule fois
    final sectionTasks = sectionSnapshot.docs.map((sectionDoc) async {
      final sectionName = sectionDoc.id;

      final queries = await Future.wait([
        firestore.FirebaseFirestore.instance
            .collection('branches')
            .doc(branchName)
            .collection('sections')
            .doc(sectionName)
            .collection('teachers')
            .get(),
        firestore.FirebaseFirestore.instance
            .collection('branches')
            .doc(branchName)
            .collection('sections')
            .doc(sectionName)
            .collection('students')
            .get(),
      ]);

      final teachersSnapshot = queries[0] as firestore.QuerySnapshot;
      final studentsSnapshot = queries[1] as firestore.QuerySnapshot;

      if (teachersSnapshot.docs.isEmpty || studentsSnapshot.docs.isEmpty) return;

      final firstTeacher = teachersSnapshot.docs.first;

      final teacherInfo = {
        'teacherID': firstTeacher.id,
        'teacherName': firstTeacher['name'] ?? 'unknown',
        'teacherGender': firstTeacher['gender'] ?? 'unknown',
        'sectionName': sectionName,
        'supervisorID': supervisorID,
      };

      teacherInfoBatch.add(teacherInfo);
      sectionInfoBatch.add({
        'sectionName': sectionName,
        'teacherName': firstTeacher['name'] ?? 'unknown',
        'teacherGender': firstTeacher['gender'] ?? 'unknown',
        'supervisorID': supervisorID,
      });

      List<Student> studentsList = [];

      final studentTasks = studentsSnapshot.docs.map((studentDoc) async {
        final studentID = studentDoc.id;

        if (studentInfoBatch.any((s) => s['studentID'] == studentID)) return;

        final studentInfo = {
          'studentID': studentID,
          'studentName': studentDoc['name'] ?? '',
          'birthday': studentDoc['birthday'] ?? '',
          'studentGender': studentDoc['gender'] ?? '',
          'sectionName': sectionName,
          'teacherName': firstTeacher['name'] ?? 'unknown',
          'studentPhone': studentDoc['phone'] ?? '',
        };

        studentInfoBatch.add(studentInfo);

        final recapData = await fetchAndSaveRecap(
          studentid: studentID,
          studentname: studentDoc['name'] ?? '',
          sectionName: sectionName,
          branch: branchName,
        );

        recapDataBatch.add(recapData);

        studentsList.add(Student(
          studentInfo: studentInfo,
          studentParts: {},
          studentAttendances: {},
          studentHomeworks: {},
          studentRecap: recapData,
        ));
      }).toList();

      await Future.wait(studentTasks);

      if (studentsList.isNotEmpty) {
  teacherInfoBatch.add(teacherInfo);
  sectionInfoBatch.add({
    'sectionName': sectionName,
    'teacherName': firstTeacher['name'] ?? 'unknown',
    'teacherGender': firstTeacher['gender'] ?? 'unknown',
    'supervisorID': supervisorID,
  });

  teacherList.add(Teacher(
    teacherInfo: teacherInfo,
    studentsNames: studentsList
        .map((s) => s.studentInfo['studentName']?.toString() ?? '')
        .toList(),
    studentsList: studentsList,
  ));
}

    }).toList();

    await Future.wait(sectionTasks);

    // ✅ Marquer que le premier superviseur est traité
    firstSupervisorDone = true;
  }

  supervisorsList.add(Supervisor(
    teachersList: teacherList,
    supervisorInfo: {
      'supervisorID': supervisorID,
      'supervisorName': supervisorName,
      'branchName': branchName,
      'directorID': director.id,
    },
  ));
}).toList();

await Future.wait(supervisorTasks);

    }).toList();

    await Future.wait(branchTasks);

    // Step 4: Perform batch inserts into SQLite
    if (!kIsWeb) {
      await Future.wait([
        sqlDatabaseHelper.batchInsertSupervisors(supervisorInfoBatch),
        sqlDatabaseHelper.batchInsertSections(sectionInfoBatch),
        sqlDatabaseHelper.batchInsertStudents(studentInfoBatch),
      ]);
    }
    return Director(
      supervisorsList: supervisorsList,
      directorInfo: directorInfo,
    );
  } catch (e) {
    showToast("خطأ في تحميل البيانات : $e");
    rethrow;
  }
}

Future<void> openWhatsApp(String phoneNumber) async {
  final Uri whatsappUri = Uri.parse("https://wa.me/$phoneNumber");

  if (await canLaunchUrl(whatsappUri)) {
    await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
  } else {
    debugPrint("Could not launch WhatsApp");
  }
}







