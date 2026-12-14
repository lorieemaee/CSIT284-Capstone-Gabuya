import 'dart:ui';

import 'package:flutter/material.dart';

import '../widgets/login_backdrop.dart';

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
    final colorScheme = Theme.of(context).colorScheme;
    const panelRadius = BorderRadius.all(Radius.circular(28));

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: LoginBackdrop()),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  key: const Key('login-glass-panel'),
                  decoration: BoxDecoration(
                    borderRadius: panelRadius,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF304860).withValues(alpha: 0.16),
                        blurRadius: 36,
                        offset: const Offset(0, 18),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: panelRadius,
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xDFFFFFFF),
                          borderRadius: panelRadius,
                          border: Border.all(
                            color: const Color(0xCCFFFFFF),
                            width: 1.2,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              CircleAvatar(
                                radius: 36,
                                backgroundColor: colorScheme.primaryContainer,
                                foregroundColor: colorScheme.onPrimaryContainer,
                                child: const Icon(
                                  Icons.menu_book_rounded,
                                  size: 38,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                'Book Borrowing Tracker',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Sign in with your student ID',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                              ),
                              const SizedBox(height: 28),
                              TextField(
                                key: const Key('student-id-field'),
                                controller: _studentIdController,
                                decoration: const InputDecoration(
                                  labelText: 'Student ID',
                                  prefixIcon: Icon(Icons.badge_outlined),
                                  filled: true,
                                  fillColor: Color(0xBFFFFFFF),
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
                                  style: TextStyle(color: colorScheme.error),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                              const SizedBox(height: 24),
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}
