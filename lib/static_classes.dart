import 'package:flutter/material.dart';

import 'package:cloud_firestore/cloud_firestore.dart' as firestore;




firestore.FirebaseFirestore firestore1 = firestore.FirebaseFirestore.instance;

List<String> userTypesList = ['طالب', 'أستاذ', 'مشرف', 'مدير', 'مسؤول بيانات'];
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

String globalcurrentusertype = "";
String globalcurrentuserbranch = "";
String globalcurrentusername ="";

// grades
class AMMAItem {
  final List<String> items;

  AMMAItem() : items = ['النبأ-40-1.5', 'النازعات-46-1.5', 'عبس-42-1',    'التكوير-29-1',    'الانفطار-19-1',    'المطففين-19-1',    'الإنشقاق-25-1',
    'البروج-22-1',    'الطارق-17-0.5',    'الأعلى-19-0.5',    'الغاشية-26-1',    'الفجر-30-1',    'البلد-20-1',    'الشمس-15-0.5',    'الليل-21-0.5',
    'الضحى-0-0.5',    'الشرح-0-0.5',    'التين-0-0.5',    'العلق-0-0.5',    'القدر-0-0.5',    'البينة-0-0.5',    'الزلزلة-0-0.5',    'العاديات-0-0.5',    'القارعة-0-0.5',
    'التكاثر-0-0.5',    'العصر-0-0.33',    'الهمزة-0-0.33',    'الفيل-0-0.34',    'قريش-0-0.33',    'الماعون-0-0.34',    'الكوثر-0-0.33',    'الكافرون-0-0.33',
    'النصر-0-0.34',    'المسد-0-0.33',    'الإخلاص-0-0.33',   'الفلق-0-0.33','الناس-0-0.34'
  ];
}
class TABARAKItem {
  final List<String> items;

  TABARAKItem() : items = ['الملك-30-2.5', 'القلم-52-2', 'الحاقة-52-2',    'المعارج-44-2',    'نوح-28-1.5',    'الجن-28-2',    'المزمل-20-1.5',
    'المدثر-56-2',    'القيامة-40-1',    'الإنسان-31-2',    'المرسلات-50-1.5'
  ];
  
}
class AllPartsBorders {
  final List<double> start = [1, 22, 42, 62, 82, 102,122, 142, 162, 182, 202, 222, 242, 262, 282, 302, 322,342, 362, 382, 402, 422,442, 462, 482, 502, 522, 542,562, 582]; // Define manual start points
  final List<double> end = [21,  41, 61, 81, 101, 121,141, 161, 181, 201, 221, 241, 261, 281, 301, 321, 341,361, 381, 401, 421, 441,461, 481, 501, 521, 541, 561,581, 604]; // Define ; // Define manual end points

  // Function to get the start and end for a specific part
  Map<String, double> getBorders(int partNumber) {
    if (partNumber < 1 || partNumber > start.length) {
      throw Exception('Invalid part number: $partNumber');
    }
    return {
      "start": start[partNumber - 1],
      "end": end[partNumber - 1],
    };
  }
}

// user classes
class Student {
  Map<String, dynamic> studentInfo;
  Map<String, dynamic> studentParts;
  Map<String, dynamic> studentAttendances;
  Map<String, dynamic> studentHomeworks = {};
  Map<String, dynamic> studentRecap = {};

  Student({
    required this.studentInfo,
    required this.studentParts,
    required this.studentAttendances,
    required this.studentHomeworks,
    required this.studentRecap,
  });

    // Factory constructor to create a Student object from a Map
  factory Student.fromMap(Map<String, dynamic> map) {
    return Student(
      studentInfo: map['studentInfo'] ?? {},
      studentParts: map['studentParts'] ?? {},
      studentAttendances : map['studentAttendances']?? {},
      studentHomeworks : map['studentHomeworks']?? {},
      studentRecap : map['studentRecap']?? {},
    );
  }
}

class Teacher {
  Map<String, dynamic> teacherInfo;
  List<String> studentsNames;
  List<Student> studentsList;
  Teacher({
    required this.teacherInfo,
    required this.studentsNames,
    required this.studentsList,

  });
}

class Supervisor {
  List<Teacher> teachersList;
  Map<String, dynamic> supervisorInfo;

  Supervisor({
    required this.teachersList,
    required this.supervisorInfo,
  });
}

class Director {
  List<Supervisor> supervisorsList;
  Map<String, dynamic> directorInfo;

  Director({
    required this.supervisorsList,
    required this.directorInfo,
  });
}

// homeworks
Map<String, dynamic> studentHomeworks = {};

// Student Recap
Map<String, dynamic> studentRecap = {};
