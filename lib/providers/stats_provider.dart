import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

import '../core/database.dart';
import '../models/folder.dart';
import '../models/note.dart';

/// Dashboard statistics: folder count, note count, total storage.
class DashboardStats {
  final int folderCount;
  final int noteCount;
  final double totalSizeKb;

  const DashboardStats({
    required this.folderCount,
    required this.noteCount,
    required this.totalSizeKb,
  });

  String get formattedSize {
    if (totalSizeKb >= 1024) {
      return '${(totalSizeKb / 1024).toStringAsFixed(1)} MB';
    }
    return '${totalSizeKb.toStringAsFixed(0)} KB';
  }
}

final dashboardStatsProvider =
    AsyncNotifierProvider<DashboardStatsNotifier, DashboardStats>(
  DashboardStatsNotifier.new,
);

class DashboardStatsNotifier extends AsyncNotifier<DashboardStats> {
  Isar get _isar => ref.read(isarProvider);

  @override
  Future<DashboardStats> build() => _compute();

  Future<DashboardStats> _compute() async {
    final folderCount = await _isar.folders.count();
    final noteCount = await _isar.notes.count();

    // ponytail: aggregate sizeKb via Isar property query, not findAll()
    // This avoids loading every Note object into memory.
    final totalSizeKb =
        await _isar.notes.where().sizeKbProperty().sum();

    return DashboardStats(
      folderCount: folderCount,
      noteCount: noteCount,
      totalSizeKb: totalSizeKb,
    );
  }

  Future<void> refresh() async {
    state = AsyncData(await _compute());
  }
}
