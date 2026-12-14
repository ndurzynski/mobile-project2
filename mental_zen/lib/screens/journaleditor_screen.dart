import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mental_zen/screens/journallist_screen.dart';
import 'package:image_field/image_field.dart';

class JournalEditorScreen extends StatefulWidget {
  const JournalEditorScreen({super.key});

  @override
  State<JournalEditorScreen> createState() => _JournalEditorState();
}

class _JournalEditorState extends State<JournalEditorScreen> {
  //TODO: Implement JournalEditor Screen

  final _formKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _journalController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  bool _isSaving = false;

  DateTime? _selectedDate;
  List<ImageAndCaptionModel> _selectedImages = [];

  @override
  void dispose() {
    _titleController.dispose();
    _journalController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        // Format as YYYY-MM-DD (or use the `intl` package for custom formats)
        _dateController.text =
            "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  // Save the journal and its images to Firebase.
  Future<void> _saveEntry() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in before saving.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final entryId = FirebaseFirestore.instance
          .collection('journals')
          .doc()
          .id;
      final imageData = <Map<String, String>>[];

      for (var index = 0; index < _selectedImages.length; index++) {
        final selectedImage = _selectedImages[index];
        final file = selectedImage.file;
        final Uint8List bytes = file is Uint8List
            ? file
            : await file.readAsBytes();
        final fileName =
            '${entryId}_${index}_${DateTime.now().microsecondsSinceEpoch}';
        final storageRef = FirebaseStorage.instance
            .ref()
            .child('journal_images')
            .child(user.uid)
            .child(entryId)
            .child(fileName);

        await storageRef.putData(bytes);
        final downloadUrl = await storageRef.getDownloadURL();
        imageData.add({'url': downloadUrl, 'caption': selectedImage.caption});
      }

      await FirebaseFirestore.instance.collection('journals').add({
        'id': entryId,
        'userId': user.uid,
        'title': _titleController.text.trim(),
        'date': Timestamp.fromDate(_selectedDate!),
        'journalEntry': _journalController.text.trim(),
        'images': imageData,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Journal entry saved')));
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (context) => JournalListScreen()),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save journal entry: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // TODO: Cancel Journal Entry
  Future<void> _cancelEntry() async {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (context) => JournalListScreen()));

    return;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Journal Entry'),
        backgroundColor: Colors.purple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const Text(
                  'Journal Entry',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),

                // Title
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    prefixIcon: Icon(Icons.email),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a title.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                //TODO: Add Date Form Picker
                TextFormField(
                  controller: _dateController,
                  readOnly: true, // Prevents keyboard from opening
                  onTap: _pickDate,
                  decoration: const InputDecoration(
                    labelText: 'Select Date',
                    suffixIcon: Icon(Icons.calendar_today),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please select a date';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Journal Entry
                TextFormField(
                  controller: _journalController,
                  minLines: 5,
                  maxLines: 10,
                  decoration: const InputDecoration(
                    labelText: 'Journal Entry',
                    prefixIcon: Icon(Icons.email),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please add to your journal entry.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Image Uploader
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Add Images',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 8),
                ImageField(
                  files: _selectedImages,
                  multipleUpload: true,
                  cardinality: 5,
                  enabledCaption: true,
                  onSave: (images) {
                    setState(() {
                      _selectedImages = images ?? [];
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Save Button
                ElevatedButton(
                  onPressed: _isSaving ? null : _saveEntry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 12,
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : const Text(
                          'Save',
                          style: TextStyle(fontSize: 18, color: Colors.black),
                        ),
                ),
                const SizedBox(height: 16),

                // Cancel Button
                ElevatedButton(
                  onPressed: () {
                    _cancelEntry();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 12,
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
