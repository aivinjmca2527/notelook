import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';

/// Screen 7 — DocumentViewerScreen
/// (route: /repository/course/:courseId/doc/:docId)
/// Back arrow, download icon, title, metadata, skeleton blocks, read button.
class DocumentViewerScreen extends StatelessWidget {
  const DocumentViewerScreen({
    super.key,
    required this.courseId,
    required this.docId,
  });

  final String courseId;
  final String docId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Document'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_outlined),
            onPressed: () {
              // TODO: download document
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Document title
            Text(
              'Document Title',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            // Metadata row
            Wrap(
              spacing: 16,
              children: [
                Text(
                  'Author Name',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  '0 pages',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  '0 MB',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Skeleton placeholder blocks
            Expanded(
              child: ListView.separated(
                itemCount: 6,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, index) {
                  final heights = [80.0, 40.0, 120.0, 60.0, 100.0, 40.0];
                  return Container(
                    height: heights[index],
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      // Read Fullscreen pill
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // TODO: fullscreen read mode
        },
        label: const Text('Read Fullscreen'),
        icon: const Icon(Icons.fullscreen),
      ),
    );
  }
}
