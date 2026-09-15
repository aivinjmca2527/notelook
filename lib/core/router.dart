import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../screens/dashboard/local_archive_dashboard.dart';
import '../screens/folder/folder_detail_screen.dart';
import '../screens/note/note_reader_screen.dart';
import '../screens/new_entry/new_entry_sheet.dart';
import '../screens/repository/institutional_repository_screen.dart';
import '../screens/course/course_detail_screen.dart';
import '../screens/document/document_viewer_screen.dart';
import '../screens/share/share_screen.dart';

/// Named route constants for type-safe navigation.
class AppRoutes {
  AppRoutes._();

  static const String dashboard = '/';
  static const String folder = '/folder/:id';
  static const String note = '/folder/:folderId/note/:noteId';
  static const String newEntry = '/new-entry';
  static const String repository = '/repository';
  static const String course = '/repository/course/:id';
  static const String document = '/repository/course/:courseId/doc/:docId';
  static const String share = '/share';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.dashboard,
  routes: [
    GoRoute(
      path: '/',
      name: 'dashboard',
      builder: (context, state) => const LocalArchiveDashboard(),
    ),
    GoRoute(
      path: '/folder/:id',
      name: 'folder',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return FolderDetailScreen(folderId: id);
      },
    ),
    GoRoute(
      path: '/folder/:folderId/note/:noteId',
      name: 'note',
      builder: (context, state) {
        final folderId = state.pathParameters['folderId']!;
        final noteId = state.pathParameters['noteId']!;
        return NoteReaderScreen(folderId: folderId, noteId: noteId);
      },
    ),
    GoRoute(
      path: '/new-entry',
      name: 'newEntry',
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const NewEntrySheet(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          );
        },
      ),
    ),
    GoRoute(
      path: '/repository',
      name: 'repository',
      builder: (context, state) => const InstitutionalRepositoryScreen(),
    ),
    GoRoute(
      path: '/repository/course/:id',
      name: 'course',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return CourseDetailScreen(courseId: id);
      },
    ),
    GoRoute(
      path: '/repository/course/:courseId/doc/:docId',
      name: 'document',
      builder: (context, state) {
        final courseId = state.pathParameters['courseId']!;
        final docId = state.pathParameters['docId']!;
        return DocumentViewerScreen(courseId: courseId, docId: docId);
      },
    ),
    GoRoute(
      path: '/share',
      name: 'share',
      builder: (context, state) => const ShareScreen(),
    ),
  ],
);
