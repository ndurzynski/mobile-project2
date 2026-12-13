import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mental_zen/screens/journaleditor_screen.dart';

class JournalListScreen extends StatefulWidget {
  const JournalListScreen({super.key});

  @override
  State<JournalListScreen> createState() => _JournalListState();
}

class _JournalListState extends State<JournalListScreen> {
  int _days = -1;
  bool _busy = false;
  String? _error;

  Future<void> _deleteEntry(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete journal entry?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final data = document.data();
      final images = (data?['images'] as List<dynamic>? ?? []);
      for (final image in images) {
        final url = image is Map ? image['url'] as String? : null;
        if (url != null) {
          try {
            await FirebaseStorage.instance.refFromURL(url).delete();
          } on FirebaseException {
            // Continue deleting the entry even if an image is already missing.
          }
        }
      }
      await document.reference.delete();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not delete entry: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openEntry(DocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data() ?? {};
    final date = data['date'] is Timestamp
        ? (data['date'] as Timestamp).toDate()
        : null;
    final images = (data['images'] as List<dynamic>? ?? []);

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text((data['title'] as String?) ?? 'Journal Entry'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (date != null)
                Text(
                  '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              const SizedBox(height: 12),
              Text((data['journalEntry'] as String?) ?? ''),
              for (final image in images) ...[
                const SizedBox(height: 12),
                if (image is Map && image['url'] is String)
                  Image.network(
                    image['url'] as String,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                if (image is Map &&
                    (image['caption'] as String? ?? '').isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(image['caption'] as String),
                  ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final cutoff = now.subtract(Duration(days: _days));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Journal List'),
        backgroundColor: Colors.purple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const Text(
                'My Journal',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (context) => JournalEditorScreen(),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 12,
                  ),
                ),
                child: const Text('New Entry'),
              ),
              const SizedBox(height: 20),

              DropdownMenu<int>(
                initialSelection: -1,
                dropdownMenuEntries: const [
                  DropdownMenuEntry(value: -1, label: 'All Time'),
                  DropdownMenuEntry(value: 1, label: 'Past Day'),
                  DropdownMenuEntry(value: 3, label: 'Past 3 Days'),
                  DropdownMenuEntry(value: 7, label: 'Past Week'),
                  DropdownMenuEntry(value: 31, label: 'Past Month'),
                ],
                onSelected: (value) {
                  if (value != null) setState(() => _days = value);
                },
              ),
              const SizedBox(height: 16),

              if (_error != null)
                Text(_error!, style: const TextStyle(color: Colors.red)),
              if (_busy) const LinearProgressIndicator(),

              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('journals')
                    .where(
                      'userId',
                      isEqualTo: FirebaseAuth.instance.currentUser?.uid,
                    )
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text(
                      'Could not load journal entries: ${snapshot.error}',
                    );
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    );
                  }

                  final entries =
                      snapshot.data?.docs.toList() ??
                      <DocumentSnapshot<Map<String, dynamic>>>[];
                  entries.sort((a, b) {
                    final aData = a.data();
                    final bData = b.data();
                    final aTime =
                        (aData?['createdAt'] as Timestamp?)?.toDate() ??
                        DateTime(1900);
                    final bTime =
                        (bData?['createdAt'] as Timestamp?)?.toDate() ??
                        DateTime(1900);
                    return bTime.compareTo(aTime);
                  });

                  final filteredEntries = _days == -1
                      ? entries
                      : entries.where((document) {
                          final data = document.data();
                          final date = data?['date'] is Timestamp
                              ? (data!['date'] as Timestamp).toDate()
                              : null;
                          return date != null && date.isAfter(cutoff);
                        }).toList();

                  if (filteredEntries.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.only(top: 24),
                      child: Text('No journal entries found.'),
                    );
                  }

                  return Column(
                    children: filteredEntries.map((document) {
                      final data = document.data();
                      final date = data?['date'] is Timestamp
                          ? (data!['date'] as Timestamp).toDate()
                          : null;
                      final title = data?['title'] as String? ?? 'Untitled';

                      return Card(
                        child: ListTile(
                          title: Text(title),
                          subtitle: date == null
                              ? null
                              : Text(
                                  '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
                                ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Open',
                                icon: const Icon(Icons.open_in_new),
                                onPressed: () => _openEntry(document),
                              ),
                              IconButton(
                                tooltip: 'Delete',
                                icon: const Icon(Icons.delete),
                                onPressed: _busy
                                    ? null
                                    : () => _deleteEntry(document),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
