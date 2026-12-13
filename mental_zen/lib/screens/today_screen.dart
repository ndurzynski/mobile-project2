import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import '../mood_service.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayState();
}

class _TodayState extends State<TodayScreen> {
  final MoodService _moodService = MoodService();
  final List<String> _moodLabels = ['Very bad', 'Bad', 'Okay', 'Good', 'Great'];

  DateTime _selectedDate = DateTime.now();
  int? _selectedMood;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadMood();
  }

  Future<void> _loadMood() async {
    final date = _selectedDate;
    setState(() {
      _isLoading = true;
      _loadError = null;
      _selectedMood = null;
    });
    try {
      final mood = await _moodService.loadMood(date);
      if (!mounted || date != _selectedDate) return;
      setState(() => _selectedMood = mood);
    } catch (error, stack) {
      debugPrint('loadMood failed: ${_describeError(error)}');
      debugPrintStack(stackTrace: stack);
      if (!mounted || date != _selectedDate) return;
      setState(
        () => _loadError = 'Could not load your mood: ${_describeError(error)}',
      );
    } finally {
      if (mounted && date == _selectedDate) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _describeError(Object error) {
    if (error is FirebaseException) {
      return '[${error.plugin}/${error.code}] ${error.message ?? ''}';
    }
    return error.toString();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    _selectedDate = picked;
    _loadMood();
  }

  Future<void> _saveMood() async {
    if (_selectedMood == null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(content: Text('Please pick a mood.')));
      return;
    }

    setState(() => _isSaving = true);
    String message;
    try {
      await _moodService.saveMood(_selectedDate, _selectedMood!);
      message = 'Mood saved.';
    } catch (error) {
      debugPrint('saveMood failed: ${_describeError(error)}');
      message = 'Could not save your mood: ${_describeError(error)}';
    }
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Today'),
        backgroundColor: Colors.purple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                const Text(
                  'How are you feeling?',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),

                OutlinedButton.icon(
                  onPressed: _isSaving ? null : _pickDate,
                  icon: const Icon(Icons.calendar_today),
                  label: Text(_moodService.dateKey(_selectedDate)),
                ),
                const SizedBox(height: 20),

                if (_isLoading)
                  const CircularProgressIndicator()
                else if (_loadError != null)
                  Column(
                    children: [
                      Text(
                        _loadError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red),
                      ),
                      TextButton(
                        onPressed: _loadMood,
                        child: const Text('Retry'),
                      ),
                    ],
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      for (int i = 1; i <= 5; i++)
                        ChoiceChip(
                          label: Text('$i - ${_moodLabels[i - 1]}'),
                          selected: _selectedMood == i,
                          selectedColor: Colors.purple.shade100,
                          onSelected: _isSaving
                              ? null
                              : (selected) {
                                  setState(() => _selectedMood = i);
                                },
                        ),
                    ],
                  ),
                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed: _isSaving || _isLoading || _loadError != null
                      ? null
                      : _saveMood,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
