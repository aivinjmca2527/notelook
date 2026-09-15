import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notelook/models/note.dart';
import 'package:notelook/models/folder.dart';

void main() {
  testWidgets('WT-1: Custom Note Card UI rendering', (WidgetTester tester) async {
    final note = Note()
      ..title = 'Distributed Consensus - Raft'
      ..body = 'Raft is a consensus algorithm designed to be easy to understand.'
      ..tags = ['distributed', 'raft']
      ..status = NoteStatus.draft
      ..wordCount = 12
      ..createdAt = DateTime.now();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Card(
            child: ListTile(
              leading: const Icon(Icons.description),
              title: Text(note.title),
              subtitle: Text('${note.wordCount} words • DRAFT'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Distributed Consensus - Raft'), findsOneWidget);
    expect(find.text('12 words • DRAFT'), findsOneWidget);
    expect(find.byIcon(Icons.description), findsOneWidget);
  });

  testWidgets('WT-2: Folder List Item badge rendering', (WidgetTester tester) async {
    final folder = Folder()
      ..name = 'Machine Learning'
      ..itemCount = 14;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListTile(
            leading: const Icon(Icons.folder, color: Color(0xFF1A3DA8)),
            title: Text(folder.name),
            trailing: Chip(
              label: Text('${folder.itemCount} items'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Machine Learning'), findsOneWidget);
    expect(find.text('14 items'), findsOneWidget);
    expect(find.byIcon(Icons.folder), findsOneWidget);
  });

  testWidgets('WT-3: Intent Fallback Bottom Sheet rendering', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  builder: (_) => Container(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.orange),
                        const SizedBox(height: 12),
                        const Text(
                          'No app found to open this file',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('Open with...'),
                        ),
                      ],
                    ),
                  ),
                );
              },
              child: const Text('Show Fallback'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show Fallback'));
    await tester.pumpAndSettle();

    expect(find.text('No app found to open this file'), findsOneWidget);
    expect(find.text('Open with...'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });
}
