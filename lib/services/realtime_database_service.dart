import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/book.dart';
import '../models/borrowing_history_entry.dart';

class RealtimeDatabaseService {
  RealtimeDatabaseService({http.Client? httpClient})
    : _ownsHttpClient = httpClient == null,
      _httpClient = httpClient ?? http.Client();

  static const _databaseHost =
      'gabuya-capstone-default-rtdb.asia-southeast1.firebasedatabase.app';
  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static final _booksUri = Uri.https(_databaseHost, 'books.json');
  static final _historyUri = Uri.https(_databaseHost, 'borrowing-history.json');

  final http.Client _httpClient;
  final bool _ownsHttpClient;

  void close() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }

  Future<Object?> _requestJson(String method, Uri uri, {Object? body}) async {
    final request = http.Request(method, uri);
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final streamedResponse = await _httpClient.send(request);
    final response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw DatabaseRequestException(
        'Database request failed (${response.statusCode}).',
      );
    }

    final responseBody = response.body.trim();
    return responseBody.isEmpty ? null : jsonDecode(responseBody);
  }

  Future<List<Book>> loadBooks() async {
    final data = await _requestJson('GET', _booksUri);
    if (data == null ||
        (data is Map && data.isEmpty) ||
        (data is List && data.every((value) => value == null))) {
      final books = _initialBooks();
      await _requestJson(
        'PUT',
        _booksUri,
        body: {
          for (final book in books) book.id: book.toRealtimeDatabaseJson(),
        },
      );
      return books;
    }

    if (data is Map<String, dynamic>) {
      return [
        for (final entry in data.entries)
          Book.fromRealtimeDatabase(id: entry.key, value: entry.value),
      ];
    }

    if (data is List) {
      return [
        for (var index = 0; index < data.length; index++)
          if (data[index] != null)
            Book.fromRealtimeDatabase(id: index.toString(), value: data[index]),
      ];
    }

    throw const FormatException(
      'The books path must contain a JSON object or array.',
    );
  }

  Future<List<BorrowingHistoryEntry>> loadHistory() async {
    final data = await _requestJson('GET', _historyUri);
    if (data == null) {
      return [];
    }
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'The borrowing history path must contain a JSON object.',
      );
    }

    final records = <BorrowingHistoryEntry>[];
    for (final entry in data.entries) {
      final value = entry.value;
      if (value is! Map<String, dynamic> ||
          value['message'] is! String ||
          value['timestamp'] is! String) {
        throw const FormatException('A borrowing history record is invalid.');
      }

      final timestamp = DateTime.tryParse(value['timestamp'] as String);
      if (timestamp == null) {
        throw const FormatException(
          'A borrowing history timestamp is invalid.',
        );
      }
      records.add(
        BorrowingHistoryEntry(
          message: value['message'] as String,
          timestamp: timestamp,
        ),
      );
    }
    records.sort(
      (first, second) => second.timestamp.compareTo(first.timestamp),
    );
    return [
      for (final record in records)
        BorrowingHistoryEntry(
          message: _formatHistoryMessage(record.message),
          timestamp: record.timestamp,
        ),
    ];
  }

  Future<Book> addBook(Book book) async {
    final response = await _requestJson(
      'POST',
      _booksUri,
      body: book.toRealtimeDatabaseJson(),
    );
    if (response is! Map<String, dynamic> || response['name'] is! String) {
      throw const FormatException('The database did not return a book ID.');
    }

    return Book(
      id: response['name'] as String,
      title: book.title,
      author: book.author,
      isBorrowed: false,
    );
  }

  Future<void> updateBook(Book currentBook, Book editedBook) async {
    await _requestJson(
      'PATCH',
      Uri.https(
        _databaseHost,
        'books/${Uri.encodeComponent(currentBook.id)}.json',
      ),
      body: {'title': editedBook.title, 'author': editedBook.author},
    );
  }

  Future<void> updateBorrowStatus({
    required Book book,
    required bool isBorrowed,
    required DateTime? dueDate,
  }) async {
    await _requestJson(
      'PATCH',
      Uri.https(_databaseHost, 'books/${Uri.encodeComponent(book.id)}.json'),
      body: {
        'isBorrowed': isBorrowed,
        'dueDate': dueDate?.toUtc().toIso8601String(),
      },
    );
  }

  Future<BorrowingHistoryEntry> saveBorrowingHistory({
    required Book book,
    required bool isBorrowed,
    required DateTime actionTime,
  }) async {
    final message =
        '${isBorrowed ? 'Borrowed' : 'Returned'} "${book.title}" '
        'on ${_formatHistoryDate(actionTime)}';
    final timestamp = actionTime.toUtc();
    await _requestJson(
      'POST',
      _historyUri,
      body: {'message': message, 'timestamp': timestamp.toIso8601String()},
    );
    return BorrowingHistoryEntry(message: message, timestamp: timestamp);
  }

  Future<void> deleteBook(Book book) async {
    await _requestJson(
      'DELETE',
      Uri.https(_databaseHost, 'books/${Uri.encodeComponent(book.id)}.json'),
    );
  }

  String _formatHistoryMessage(String message) {
    final dateMatch = RegExp(r' on (\d{4}-\d{2}-\d{2})$').firstMatch(message);
    if (dateMatch == null) {
      return message;
    }

    final date = DateTime.tryParse(dateMatch.group(1)!);
    if (date == null) {
      return message;
    }

    return message.replaceRange(
      dateMatch.start,
      dateMatch.end,
      ' on ${_formatHistoryDate(date)}',
    );
  }

  String _formatHistoryDate(DateTime date) {
    return '${_monthNames[date.month - 1]} ${date.day}, ${date.year}';
  }

  List<Book> _initialBooks() => [
    Book(
      id: 'sample-1',
      title: 'Flutter in Action',
      author: 'Eric Windmill',
      isBorrowed: false,
    ),
    Book(
      id: 'sample-2',
      title: 'Clean Code',
      author: 'Robert C. Martin',
      isBorrowed: false,
    ),
    Book(
      id: 'sample-3',
      title: 'Pragmatic Programmer',
      author: 'Andrew Hunt',
      isBorrowed: false,
    ),
    Book(
      id: 'sample-4',
      title: 'Designing Data-Intensive Applications',
      author: 'Martin Kleppmann',
      isBorrowed: false,
    ),
    Book(
      id: 'sample-5',
      title: 'The Hobbit',
      author: 'J.R.R. Tolkien',
      isBorrowed: false,
    ),
    Book(
      id: 'sample-6',
      title: 'To Kill a Mockingbird',
      author: 'Harper Lee',
      isBorrowed: false,
    ),
    Book(
      id: 'sample-7',
      title: '1984',
      author: 'George Orwell',
      isBorrowed: false,
    ),
    Book(
      id: 'sample-8',
      title: 'The Great Gatsby',
      author: 'F. Scott Fitzgerald',
      isBorrowed: false,
    ),
    Book(
      id: 'sample-9',
      title: 'The Alchemist',
      author: 'Paulo Coelho',
      isBorrowed: false,
    ),
    Book(
      id: 'sample-10',
      title: 'The Lord of the Rings',
      author: 'J.R.R. Tolkien',
      isBorrowed: false,
    ),
  ];
}

class DatabaseRequestException implements Exception {
  const DatabaseRequestException(this.message);

  final String message;
}
