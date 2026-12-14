import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../auth_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsScreen> {
  final AuthService _auth = AuthService();
  bool _isSigningOut = false;

  final List<Map<String, String>> _resources = [
    {
      'id': '988-get-help',
      'title': '988 Suicide & Crisis Lifeline: Get Help',
      'category': 'Crisis support',
      'url': 'https://988lifeline.org/get-help/',
    },
    {
      'id': 'samhsa-national-helpline',
      'title': 'SAMHSA National Helpline',
      'category': 'Find help',
      'url': 'https://www.samhsa.gov/find-help/helplines/national-helpline',
    },
    {
      'id': 'samhsa-findtreatment',
      'title': 'FindTreatment.gov (SAMHSA)',
      'category': 'Find help',
      'url': 'https://findtreatment.gov/',
    },
    {
      'id': 'nimh-find-help',
      'title': 'NIMH: Help for Mental Illnesses',
      'category': 'Find help',
      'url': 'https://www.nimh.nih.gov/health/find-help',
    },
    {
      'id': 'nimh-caring',
      'title': 'NIMH: Caring for Your Mental Health',
      'category': 'Learn',
      'url': 'https://www.nimh.nih.gov/health/topics/caring-for-your-mental-health',
    },
    {
      'id': 'nimh-depression',
      'title': 'NIMH: Depression',
      'category': 'Learn',
      'url': 'https://www.nimh.nih.gov/health/topics/depression',
    },
  ];
  final List<String> _categories = [
    'All',
    'Crisis support',
    'Find help',
    'Learn',
  ];
  String _selectedCategory = 'All';
  Set<String> _bookmarks = {};
  bool _bookmarksLoading = true;
  String? _bookmarkError;
  String? _savingId;

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
  }

  CollectionReference<Map<String, dynamic>> _bookmarksCollection() {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(_auth.currentUser!.uid)
        .collection('bookmarks');
  }

  Future<void> _loadBookmarks() async {
    setState(() {
      _bookmarksLoading = true;
      _bookmarkError = null;
    });
    try {
      final snapshot = await _bookmarksCollection().get();
      if (!mounted) return;
      setState(() {
        _bookmarks = snapshot.docs.map((doc) => doc.id).toSet();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _bookmarkError = 'Could not load bookmarks: $error');
    } finally {
      if (mounted) setState(() => _bookmarksLoading = false);
    }
  }

  Future<void> _toggleBookmark(String id) async {
    setState(() => _savingId = id);
    try {
      if (_bookmarks.contains(id)) {
        await _bookmarksCollection().doc(id).delete();
        if (!mounted) return;
        setState(() => _bookmarks.remove(id));
      } else {
        await _bookmarksCollection().doc(id).set({
          'resourceId': id,
          'savedAt': FieldValue.serverTimestamp(),
        });
        if (!mounted) return;
        setState(() => _bookmarks.add(id));
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text('Could not update bookmark: $error')),
        );
    } finally {
      if (mounted) setState(() => _savingId = null);
    }
  }

  Future<void> _signOut() async {
    setState(() => _isSigningOut = true);
    try {
      await _auth.signOut();
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSigningOut = false);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text('Could not sign out: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = _auth.currentUser?.email ?? 'Unknown';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.purple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                const Text('Signed in as', style: TextStyle(fontSize: 16)),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _isSigningOut ? null : _signOut,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 12,
                    ),
                  ),
                  child: _isSigningOut
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : const Text(
                          'Sign out',
                          style: TextStyle(fontSize: 18, color: Colors.black),
                        ),
                ),
                const SizedBox(height: 32),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Wellness resources',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'General information, not professional care. In the U.S., '
                      'call or text 988 for crisis support; call 911 for '
                      'immediate danger.',
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final category in _categories)
                          ChoiceChip(
                            label: Text(category),
                            selected: _selectedCategory == category,
                            selectedColor: Colors.purple.shade100,
                            onSelected: (selected) {
                              setState(() => _selectedCategory = category);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_bookmarksLoading)
                      const LinearProgressIndicator(color: Colors.purple)
                    else if (_bookmarkError != null)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _bookmarkError!,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                          TextButton(
                            onPressed: _loadBookmarks,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    for (final resource in _resources)
                      if (_selectedCategory == 'All' ||
                          resource['category'] == _selectedCategory)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        resource['title']!,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(resource['category']!),
                                      const SizedBox(height: 4),
                                      SelectableText(resource['url']!),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed:
                                      _bookmarksLoading ||
                                          _bookmarkError != null ||
                                          _savingId != null
                                      ? null
                                      : () => _toggleBookmark(resource['id']!),
                                  icon: Icon(
                                    _bookmarks.contains(resource['id'])
                                        ? Icons.bookmark
                                        : Icons.bookmark_border,
                                    color: Colors.purple,
                                  ),
                                  tooltip: _bookmarks.contains(resource['id'])
                                      ? 'Remove bookmark'
                                      : 'Bookmark',
                                ),
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
