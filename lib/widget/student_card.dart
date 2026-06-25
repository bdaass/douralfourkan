import 'package:flutter/material.dart';
import '../common_functions.dart';
class StudentCard extends StatelessWidget {
  final String studentName;
  final String ageText;
  final String section;
  final String teacherName;
  final String genderIcon;
  final String branch;
  final Key? keyCard;

  const StudentCard({
    Key? key,
    required this.studentName,
    required this.ageText,
    required this.section,
    required this.teacherName,
    required this.genderIcon,
    required this.branch,
    this.keyCard,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    double fontSize = calculateFontSize(context, studentName);

    return Positioned(
      top: 80, // Adjust as needed for overlap
      left: 16,
      right: 16,
      child: Card(
        key: keyCard, // Assign the key here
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
                  // Name, Age, and Branch aligned to the right
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          studentName.isNotEmpty ? studentName : "",
                          style: TextStyle(
                            fontSize: fontSize,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF00796B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ageText.isNotEmpty ? ageText : "",
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'sans-serif-condensed',
                          ),
                        ),
                        Text(
                          " الفرع : $branch",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontFamily: 'sans-serif-condensed',
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Student Logo (girl or boy)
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
                      const Text(
                        "الحلقة :",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF00796B),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        section.isNotEmpty ? section : "",
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'sans-serif-condensed',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8), // Space between rows
                  // First Row: Teacher Name and its Title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      const Text(
                        " الأستاذ (ة) :",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF00796B),
                        ),
                      ),
                      const SizedBox(width: 8), // Space between title and value
                      Text(
                        teacherName.isNotEmpty ? teacherName : "",
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'sans-serif-condensed',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }


}
