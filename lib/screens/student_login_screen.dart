import 'package:flutter/material.dart';

class StudentLoginScreen extends StatefulWidget {
  const StudentLoginScreen({
    required this.allowedStudentId,
    required this.onAuthenticated,
    super.key,
  });

  final String? allowedStudentId;
  final ValueChanged<String> onAuthenticated;

  @override
  State<StudentLoginScreen> createState() => _StudentLoginScreenState();
}

class _StudentLoginScreenState extends State<StudentLoginScreen> {
  final _studentIdController = TextEditingController();
  String? _errorMessage;

  bool get _isConfigured =>
      widget.allowedStudentId != null &&
      widget.allowedStudentId!.trim().isNotEmpty;

  @override
  void dispose() {
    _studentIdController.dispose();
    super.dispose();
  }

  void _signIn() {
    final enteredStudentId = _studentIdController.text.trim();
    if (enteredStudentId.isEmpty) {
      setState(() => _errorMessage = 'Enter your student ID.');
      return;
    }

    if (!_isConfigured) {
      setState(
        () => _errorMessage =
            'Demo login is not configured. Run with '
            '--dart-define=DEMO_STUDENT_ID=<your student ID>.',
      );
      return;
    }

    if (enteredStudentId != widget.allowedStudentId!.trim()) {
      setState(() => _errorMessage = 'That student ID is not recognized.');
      return;
    }

    widget.onAuthenticated(enteredStudentId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .primaryContainer,
                      foregroundColor: Theme.of(context)
                          .colorScheme
                          .onPrimaryContainer,
                      child: const Icon(Icons.menu_book_rounded, size: 38),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Book Borrowing Tracker',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sign in with your student ID',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      key: const Key('student-id-field'),
                      controller: _studentIdController,
                      decoration: const InputDecoration(
                        labelText: 'Student ID',
                        prefixIcon: Icon(Icons.badge_outlined),
                        border: OutlineInputBorder(),
                      ),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _signIn(),
                    ),
                    if (!_isConfigured) ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Mock login requires a student ID.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorMessage!,
                        key: const Key('login-error'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const Key('sign-in-button'),
                      onPressed: _signIn,
                      child: const Text('Sign in'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
