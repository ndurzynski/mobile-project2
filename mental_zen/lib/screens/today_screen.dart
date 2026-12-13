import 'package:material_ui/material_ui.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayState();
}

class _TodayState extends State<TodayScreen> {
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    //TODO: Implement Today Screen

    return Scaffold(
      appBar: AppBar(
        title: const Text('Today'),
        backgroundColor: Colors.purple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(children: [Text('')]),
          ),
        ),
      ),
    );
  }
}
