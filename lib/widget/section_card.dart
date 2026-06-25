import 'package:flutter/material.dart';
import '../common_functions.dart';

class SectionCard extends StatelessWidget {
  final String teacherName;
  final String section;
  final String genderIcon;
  final String studentCount; // Number of students
  final String currentBranch; // Current branch

  const SectionCard({
    Key? key,
    required this.teacherName,
    required this.section,
    required this.genderIcon,
    required this.studentCount,
    required this.currentBranch,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    double fontSize = calculateFontSize(context, section);

    return Positioned(
      top: 80, // Adjust as needed for overlap
      left: 16,
      right: 16,
      child: Card(
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              // Teacher's name, branch, and gender
              _buildTeacherInfoSection(fontSize),
              const Divider(color: Color(0xFF00796B)),
              // Section details (students, branch, etc.)
              _buildSectionDetails(),
            ],
          ),
        ),
      ),
    );
  }

  // Teacher info section: name, branch, and gender
  Widget _buildTeacherInfoSection(double fontSize) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Section info (teacher section)
        Text(
          section.isNotEmpty ? section : "No section available",
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.bold,
            color: Color(0xFF00796B),
          ),
          textAlign: TextAlign.justify, // Justify the text
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "الأستاذ :",
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF00796B),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              teacherName.isNotEmpty ? teacherName : "No teacher available",
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                fontFamily: 'sans-serif-condensed',
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Section details (student count and branch)
  Widget _buildSectionDetails() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildDetailRow("عدد الطلاب :", studentCount),
            _buildDetailRow("الفرع :", currentBranch),
          ],
        ),
      ],
    );
  }

  // Helper function to build detail rows for student count and branch
  Widget _buildDetailRow(String label, String value) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Color(0xFF00796B),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            fontFamily: 'sans-serif-condensed',
          ),
        ),
      ],
    );
  }
}
