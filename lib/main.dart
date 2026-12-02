import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'screens/book_list_screen.dart';
import 'screens/student_login_screen.dart';

const _configuredStudentId = '24-5798-976';

void main() {
  runApp(const BookTrackerApp());
}

class BookTrackerApp extends StatelessWidget {
  const BookTrackerApp({super.key, this.httpClient, this.demoStudentId});

  final http.Client? httpClient;
  final String? demoStudentId;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Book Borrowing Tracker',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: _StudentAuthGate(
        httpClient: httpClient,
        allowedStudentId: demoStudentId ?? _configuredStudentId,
      ),
    );
  }
}

class _StudentAuthGate extends StatefulWidget {
  const _StudentAuthGate({
    required this.httpClient,
    required this.allowedStudentId,
  });

  final http.Client? httpClient;
  final String allowedStudentId;

  @override
  State<_StudentAuthGate> createState() => _StudentAuthGateState();
}

class _StudentAuthGateState extends State<_StudentAuthGate> {
  String? _signedInStudentId;

  void _signOut() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() => _signedInStudentId = null);
  }

  @override
  Widget build(BuildContext context) {
    final studentId = _signedInStudentId;
    if (studentId == null) {
      return StudentLoginScreen(
        allowedStudentId: widget.allowedStudentId,
        onAuthenticated: (id) => setState(() => _signedInStudentId = id),
      );
    }

    return BookListScreen(
      httpClient: widget.httpClient,
      studentId: studentId,
      onSignOut: _signOut,
    );
  }
}
