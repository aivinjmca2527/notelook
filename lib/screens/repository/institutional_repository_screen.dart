import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';

/// Screen 5 — InstitutionalRepositoryScreen (route: /repository)
/// AppBar: "Institutional Repository"
/// Search bar, "Departments" section header, 2-col department grid.
class InstitutionalRepositoryScreen extends StatefulWidget {
  const InstitutionalRepositoryScreen({super.key});

  @override
  State<InstitutionalRepositoryScreen> createState() =>
      _InstitutionalRepositoryScreenState();
}

class _InstitutionalRepositoryScreenState
    extends State<InstitutionalRepositoryScreen> {
  int _navIndex = 1; // Repository tab is active by default

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ── Bottom nav ─────────────────────────────────────────
      bottomNavigationBar: NavigationBar(
        selectedIndex: _navIndex,
        onDestinationSelected: (i) {
          if (i == 0) {
            context.go('/');
            return;
          }
          setState(() => _navIndex = i);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(Icons.school),
            label: 'Repository',
          ),
        ],
      ),
      appBar: AppBar(title: const Text('Institutional Repository')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Search bar
            TextField(
              decoration: InputDecoration(
                hintText: 'Search catalog...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.textSecondary,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: AppColors.surface,
              ),
            ),
            const SizedBox(height: 20),
            // Section header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Departments',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                TextButton(
                  onPressed: () {
                    // TODO: A-Z directory
                  },
                  child: Text(
                    'A-Z DIRECTORY',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Department grid placeholder
            Expanded(
              child: Center(
                child: Text(
                  'Department grid will appear here',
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
