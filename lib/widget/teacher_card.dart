import 'package:flutter/material.dart';
import '../common_functions.dart';

class TeacherCard extends StatelessWidget {
  final String teacherName;
  final String branch;
  final String section;
  final String genderIcon;
  final Key? cardKey;  // Optional key for the card if needed

  const TeacherCard({
    Key? key,
    required this.teacherName,
    required this.branch,
    required this.section,
    required this.genderIcon,
    this.cardKey,  // Key can be passed if needed
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    double fontSize = calculateFontSize(context, teacherName);

    return Positioned(
      top:  80, // Adjust as needed for overlap
      left: 16,
      right: 16,
      child: Card(
        key: cardKey,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Name, and Branch aligned to the right
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          teacherName,
                          style: TextStyle(
                             fontSize: fontSize,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF00796B),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "الفرع : $branch",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontFamily: 'sans-serif-condensed',
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Logo (girl or boy)
                  CircleAvatar(
                    radius: 40,
                    backgroundImage: AssetImage(genderIcon), // Replace with appropriate image for girl or boy
                  ),
                  const SizedBox(width: 16),
                ],
              ),
              const Divider(color: Color(0xFF00796B)),

              // Teacher and Section titles with values
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Section Title and Section
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Text(
                        "الحلقة :",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF00796B), // teal700 color for title
                        ),
                      ),
                      const SizedBox(width: 8), // Space between title and value
                      Text(
                        section.isNotEmpty ? section : "جاري التحديث",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'sans-serif-condensed',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8), // Space between rows
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
