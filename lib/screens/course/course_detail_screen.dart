import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';

/// Screen 6 — CourseDetailScreen (route: /repository/course/:id)
/// Back arrow, search icon, course title, filter chips, document list.
class CourseDetailScreen extends StatelessWidget {
  const CourseDetailScreen({super.key, required this.courseId});

  final String courseId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text('Course $courseId'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              // TODO: search within course
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Course title
            Text(
              'Course Title',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            // Filter chips
            Wrap(
              spacing: 8,
              children: const [
                ChoiceChip(label: Text('ALL'), selected: true),
                ChoiceChip(label: Text('SYLLABUS'), selected: false),
                ChoiceChip(label: Text('LECTURES'), selected: false),
                ChoiceChip(label: Text('READINGS'), selected: false),
                ChoiceChip(label: Text('ASSIGNMENTS'), selected: false),
              ],
            ),
            const SizedBox(height: 16),
            // Document list placeholder
            Expanded(
              child: Center(
                child: Text(
                  'Course documents will appear here',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
