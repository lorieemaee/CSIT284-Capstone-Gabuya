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
    const primaryColor = Color(0xFF5C7FA3);
    const pageBackground = Color(0xFFF3F6FA);
    const cardBorder = Color(0xFFDFE6EF);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      surface: const Color(0xFFFCFDFF),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Book Borrowing Tracker',
      theme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
        scaffoldBackgroundColor: pageBackground,
        appBarTheme: const AppBarTheme(
          backgroundColor: pageBackground,
          foregroundColor: Color(0xFF29394B),
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        cardTheme: CardThemeData(
          color: colorScheme.surface,
          elevation: 1,
          shadowColor: const Color(0x1429394B),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: cardBorder),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: colorScheme.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: cardBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: cardBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
          ),
        ),
        navigationDrawerTheme: NavigationDrawerThemeData(
          backgroundColor: pageBackground,
          indicatorColor: colorScheme.secondaryContainer,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFFDFE6EF),
          thickness: 1,
        ),
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFF29394B),
        ),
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
