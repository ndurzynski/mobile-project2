import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import '../mood_service.dart';

class TrendsScreen extends StatefulWidget {
  const TrendsScreen({super.key});

  @override
  State<TrendsScreen> createState() => _TrendsState();
}

class _TrendsState extends State<TrendsScreen> {
  final MoodService _moodService = MoodService();
  final List<String> _moodLabels = ['Very bad', 'Bad', 'Okay', 'Good', 'Great'];
  final String _generalPrompt =
      'What is one thing you noticed about how you felt this week?';

  List<DateTime> _days = [];
  List<int?> _moods = [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMoods();
  }

  Future<void> _loadMoods() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final now = DateTime.now();
    final days = <DateTime>[];
    for (int i = 6; i >= 0; i--) {
      days.add(DateTime(now.year, now.month, now.day - i));
    }

    try {
      final moods = <int?>[];
      for (final day in days) {
        moods.add(await _moodService.loadMood(day));
      }
      if (!mounted) return;
      setState(() {
        _days = days;
        _moods = moods;
      });
    } on FirebaseException catch (error) {
      if (!mounted) return;
      setState(() {
        _error =
            'Could not load your moods: [${error.plugin}/${error.code}] '
            '${error.message ?? ''}';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Could not load your moods: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget body;

    if (_isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_error != null) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),
            TextButton(onPressed: _loadMoods, child: const Text('Retry')),
          ],
        ),
      );
    } else {
      int total = 0;
      int count = 0;
      for (final mood in _moods) {
        if (mood != null) {
          total += mood;
          count++;
        }
      }

      String averageText;
      String reflectionPrompt;
      if (count < 2) {
        averageText = 'Average mood: Not enough data';
        reflectionPrompt = _generalPrompt;
      } else {
        averageText =
            'Average mood: ${(total / count).toStringAsFixed(1)} '
            '(from $count days)';
        if (total / count < 3) {
          reflectionPrompt = 'What might make tomorrow a little easier?';
        } else {
          reflectionPrompt =
              'What helped this week, and what do you want to continue?';
        }
      }

      body = ListView(
        children: [
          const Text(
            'Mood tracking: last 7 days',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text('This is a record of your mood entries, not a diagnosis.'),
          const SizedBox(height: 16),
          for (int i = 0; i < _days.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 100,
                    child: Text(_moodService.dateKey(_days[i])),
                  ),
                  Expanded(
                    child: _moods[i] == null
                        ? const Text('No entry')
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_moods[i]} - ${_moodLabels[_moods[i]! - 1]}',
                              ),
                              const SizedBox(height: 4),
                              LinearProgressIndicator(
                                value: _moods[i]! / 5,
                                color: Colors.purple,
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          Text(averageText, style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 24),
          const Text(
            'Reflection prompt',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text('Rule-based reflection, not medical advice.'),
          const SizedBox(height: 8),
          Text(reflectionPrompt, style: const TextStyle(fontSize: 16)),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trends'),
        backgroundColor: Colors.purple,
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadMoods,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Padding(padding: const EdgeInsets.all(16.0), child: body),
    );
  }
}
