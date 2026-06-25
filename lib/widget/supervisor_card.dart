import 'package:flutter/material.dart';

class SupervisorCard extends StatelessWidget {
  final String supervisorName;
  final String directorName;
  final String userType;
  final String currentUserBranch;

  const SupervisorCard({
    Key? key,
    required this.supervisorName,
    required this.directorName,
    required this.userType,
    required this.currentUserBranch,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 90, // Adjust for overlap
      left: 16,
      right: 16,
      child: SizedBox(
        height: 105,
        child: Card(
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  userType == "supervisor" ? supervisorName : directorName,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF00796B),
                  ),
                ),
                const Divider(
                  color: Color(0xFF00796B), // Teal color
                  thickness: 1.5, // Adjust thickness
                  indent: 40, // Left margin
                  endIndent: 40, // Right margin
                ),
                Text(
                  userType == "supervisor" 
                      ? "مشرف فرع: $currentUserBranch" 
                      : "مدير دور الفرقان للحفظ و التلاوة",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'sans-serif-condensed',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
