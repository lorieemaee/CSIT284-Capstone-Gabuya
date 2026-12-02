import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../models/book.dart';
import '../widgets/book_list_item.dart';
import 'borrowing_history_screen.dart';
import 'profile_screen.dart';

class BookListScreen extends StatefulWidget {
  const BookListScreen({
    required this.studentId,
    required this.onSignOut,
    super.key,
    this.httpClient,
  });

  final http.Client? httpClient;
  final String studentId;
  final VoidCallback onSignOut;

  @override
  State<BookListScreen> createState() => _BookListScreenState();
}

class _BookListScreenState extends State<BookListScreen> {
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

  late final http.Client _httpClient;
  late final bool _ownsHttpClient;
  final List<Book> _books = [];
  final List<String> _history = [];
  final Set<String> _pendingBookIds = {};
  String _searchQuery = '';
  int _selectedDestinationIndex = 0;
  bool _isTitleAscending = true;
  String? _loadError;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _ownsHttpClient = widget.httpClient == null;
    _httpClient = widget.httpClient ?? http.Client();
    unawaited(_loadData());
  }

  @override
  void dispose() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
    super.dispose();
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
      throw _DatabaseRequestException(
        'Database request failed (${response.statusCode}).',
      );
    }

    final responseBody = response.body.trim();
    return responseBody.isEmpty ? null : jsonDecode(responseBody);
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final books = await _loadBooks();
      final history = await _loadHistory();
      if (!mounted) {
        return;
      }

      setState(() {
        _books
          ..clear()
          ..addAll(books);
        _history
          ..clear()
          ..addAll(history);
        _isLoading = false;
      });
    } on _DatabaseRequestException catch (error) {
      _setLoadError(error.message);
    } on http.ClientException catch (error) {
      _setLoadError(error.message);
    } on FormatException catch (error) {
      _setLoadError(
        'Invalid data returned from the database: ${error.message}',
      );
    }
  }

  void _setLoadError(String message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _loadError = message;
      _isLoading = false;
    });
  }

  Future<List<Book>> _loadBooks() async {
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

  Future<List<String>> _loadHistory() async {
    final data = await _requestJson('GET', _historyUri);
    if (data == null) {
      return [];
    }
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'The borrowing history path must contain a JSON object.',
      );
    }

    final records = <_HistoryRecord>[];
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
        _HistoryRecord(
          message: value['message'] as String,
          timestamp: timestamp,
        ),
      );
    }
    records.sort(
      (first, second) => second.timestamp.compareTo(first.timestamp),
    );
    return records
        .map((record) => _formatHistoryMessage(record.message))
        .toList();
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

  Future<void> _toggleBorrowStatus(Book book) async {
    if (!_pendingBookIds.add(book.id)) {
      return;
    }
    setState(() {});

    final isBorrowed = !book.isBorrowed;
    final actionTime = DateTime.now();
    final dueDate = isBorrowed
        ? actionTime.add(const Duration(days: 14))
        : null;

    try {
      await _requestJson(
        'PATCH',
        Uri.https(_databaseHost, 'books/${Uri.encodeComponent(book.id)}.json'),
        body: {
          'isBorrowed': isBorrowed,
          'dueDate': dueDate?.toUtc().toIso8601String(),
        },
      );
      if (!mounted) {
        return;
      }

      setState(() {
        book.isBorrowed = isBorrowed;
        book.dueDate = dueDate;
      });

      final message =
          '${isBorrowed ? 'Borrowed' : 'Returned'} "${book.title}" '
          'on ${_formatHistoryDate(actionTime)}';
      try {
        await _requestJson(
          'POST',
          _historyUri,
          body: {
            'message': message,
            'timestamp': actionTime.toUtc().toIso8601String(),
          },
        );
        if (mounted) {
          setState(() => _history.insert(0, message));
        }
      } on _DatabaseRequestException catch (error) {
        _showRequestError(
          'Book status saved, but history could not be saved',
          error.message,
        );
      } on http.ClientException catch (error) {
        _showRequestError(
          'Book status saved, but history could not be saved',
          error.message,
        );
      } on FormatException catch (error) {
        _showRequestError(
          'Book status saved, but history could not be saved',
          error.message,
        );
      }
    } on _DatabaseRequestException catch (error) {
      _showRequestError('Could not update the book', error.message);
    } on http.ClientException catch (error) {
      _showRequestError('Could not update the book', error.message);
    } on FormatException catch (error) {
      _showRequestError('Could not update the book', error.message);
    } finally {
      if (mounted) {
        setState(() => _pendingBookIds.remove(book.id));
      }
    }
  }

  Future<void> _showBookDialog([Book? existingBook]) async {
    final formKey = GlobalKey<FormState>();
    var title = existingBook?.title ?? '';
    var author = existingBook?.author ?? '';

    final book = await showDialog<Book>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existingBook == null ? 'Add a book' : 'Edit book'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  autofocus: existingBook == null,
                  initialValue: existingBook?.title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter a book title'
                      : null,
                  onSaved: (value) => title = value!.trim(),
                ),
                TextFormField(
                  initialValue: existingBook?.author,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Author'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Enter an author'
                      : null,
                  onSaved: (value) => author = value!.trim(),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) {
                return;
              }
              formKey.currentState!.save();

              Navigator.pop(
                dialogContext,
                Book(
                  id: existingBook?.id ?? '',
                  title: title,
                  author: author,
                  isBorrowed: existingBook?.isBorrowed ?? false,
                  dueDate: existingBook?.dueDate,
                ),
              );
            },
            child: Text(existingBook == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );

    if (book != null && mounted) {
      if (existingBook == null) {
        await _addBook(book);
      } else {
        await _updateBook(existingBook, book);
      }
    }
  }

  Future<void> _addBook(Book book) async {
    try {
      final response = await _requestJson(
        'POST',
        _booksUri,
        body: book.toRealtimeDatabaseJson(),
      );
      if (response is! Map<String, dynamic> || response['name'] is! String) {
        throw const FormatException('The database did not return a book ID.');
      }

      final savedBook = Book(
        id: response['name'] as String,
        title: book.title,
        author: book.author,
        isBorrowed: false,
      );
      if (!mounted) {
        return;
      }

      setState(() => _books.add(savedBook));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"${savedBook.title}" added to your collection'),
        ),
      );
    } on _DatabaseRequestException catch (error) {
      _showRequestError('Could not add the book', error.message);
    } on http.ClientException catch (error) {
      _showRequestError('Could not add the book', error.message);
    } on FormatException catch (error) {
      _showRequestError('Could not add the book', error.message);
    }
  }

  Future<void> _updateBook(Book currentBook, Book editedBook) async {
    if (!_pendingBookIds.add(currentBook.id)) {
      return;
    }
    setState(() {});

    try {
      await _requestJson(
        'PATCH',
        Uri.https(
          _databaseHost,
          'books/${Uri.encodeComponent(currentBook.id)}.json',
        ),
        body: {'title': editedBook.title, 'author': editedBook.author},
      );
      if (!mounted) {
        return;
      }

      setState(() {
        final index = _books.indexWhere((book) => book.id == currentBook.id);
        if (index >= 0) {
          _books[index] = editedBook;
        }
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('"${editedBook.title}" updated')));
    } on _DatabaseRequestException catch (error) {
      _showRequestError('Could not update the book', error.message);
    } on http.ClientException catch (error) {
      _showRequestError('Could not update the book', error.message);
    } on FormatException catch (error) {
      _showRequestError('Could not update the book', error.message);
    } finally {
      if (mounted) {
        setState(() => _pendingBookIds.remove(currentBook.id));
      }
    }
  }

  Future<void> _confirmDeleteBook(Book book) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete book?'),
        content: Text('Delete "${book.title}" from your collection?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete == true && mounted) {
      await _deleteBook(book);
    }
  }

  Future<void> _deleteBook(Book book) async {
    if (!_pendingBookIds.add(book.id)) {
      return;
    }
    setState(() {});

    try {
      await _requestJson(
        'DELETE',
        Uri.https(_databaseHost, 'books/${Uri.encodeComponent(book.id)}.json'),
      );
      if (!mounted) {
        return;
      }

      setState(() => _books.removeWhere((item) => item.id == book.id));
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('"${book.title}" deleted')));
    } on _DatabaseRequestException catch (error) {
      _showRequestError('Could not delete the book', error.message);
    } on http.ClientException catch (error) {
      _showRequestError('Could not delete the book', error.message);
    } on FormatException catch (error) {
      _showRequestError('Could not delete the book', error.message);
    } finally {
      if (mounted) {
        setState(() => _pendingBookIds.remove(book.id));
      }
    }
  }

  void _showRequestError(String action, String details) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$action: $details')));
  }

  void _onNavigationDestinationSelected(int index) {
    if (index == 1) {
      if (_isLoading || _loadError != null) {
        _showRequestError(
          'Borrowing history is unavailable',
          _isLoading ? 'Please wait for the book list to load.' : _loadError!,
        );
        return;
      }
    }
    setState(() => _selectedDestinationIndex = index);
  }

  Widget _buildBookListContent(List<Book> filteredBooks) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Could not load books: $_loadError'),
              const SizedBox(height: 12),
              FilledButton(onPressed: _loadData, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search books or authors',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: _isTitleAscending
                    ? 'Sort title Z-A'
                    : 'Sort title A-Z',
                child: OutlinedButton.icon(
                  key: const Key('sort-order-button'),
                  onPressed: () {
                    setState(() {
                      _isTitleAscending = !_isTitleAscending;
                    });
                  },
                  icon: Icon(
                    _isTitleAscending
                        ? Icons.arrow_upward
                        : Icons.arrow_downward,
                  ),
                  label: Text(_isTitleAscending ? 'A-Z' : 'Z-A'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filteredBooks.isEmpty
              ? const Center(child: Text('No books found.'))
              : ListView.builder(
                  itemCount: filteredBooks.length,
                  itemBuilder: (context, index) {
                    final book = filteredBooks[index];
                    return BookListItem(
                      book: book,
                      isUpdating: _pendingBookIds.contains(book.id),
                      onEdit: () => _showBookDialog(book),
                      onDelete: () => _confirmDeleteBook(book),
                      onToggleBorrowStatus: () => _toggleBorrowStatus(book),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredBooks = _books.where((book) {
      return book.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          book.author.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
    filteredBooks.sort((first, second) {
      final titleComparison = first.title.toLowerCase().compareTo(
        second.title.toLowerCase(),
      );
      if (titleComparison == 0) {
        return first.id.compareTo(second.id);
      }
      return _isTitleAscending ? titleComparison : -titleComparison;
    });

    final title = switch (_selectedDestinationIndex) {
      1 => 'Borrowing History',
      2 => 'Profile',
      _ => 'Book Borrowing Tracker',
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final useNavigationRail = constraints.maxWidth >= 900;
        final extendNavigationRail = constraints.maxWidth >= 1200;

        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: Row(
            children: [
              if (useNavigationRail) ...[
                NavigationRail(
                  selectedIndex: _selectedDestinationIndex,
                  extended: extendNavigationRail,
                  labelType: extendNavigationRail
                      ? null
                      : NavigationRailLabelType.all,
                  onDestinationSelected: _onNavigationDestinationSelected,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.menu_book_outlined),
                      selectedIcon: Icon(Icons.menu_book),
                      label: Text('Books'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.history),
                      label: Text('Borrowing history'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.account_circle_outlined),
                      label: Text('Profile'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
              ],
              Expanded(
                child: IndexedStack(
                  index: _selectedDestinationIndex,
                  children: [
                    _buildBookListContent(filteredBooks),
                    BorrowingHistoryScreen(
                      history: List<String>.unmodifiable(_history),
                    ),
                    ProfileScreen(
                      totalBooks: _books.length,
                      borrowedBooks: _books
                          .where((book) => book.isBorrowed)
                          .length,
                      statisticsAvailable: !_isLoading && _loadError == null,
                      studentId: widget.studentId,
                      onSignOut: widget.onSignOut,
                    ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: useNavigationRail
              ? null
              : NavigationBar(
                  selectedIndex: _selectedDestinationIndex,
                  onDestinationSelected: _onNavigationDestinationSelected,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.menu_book_outlined),
                      selectedIcon: Icon(Icons.menu_book),
                      label: 'Books',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.history),
                      label: 'History',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.account_circle_outlined),
                      label: 'Profile',
                    ),
                  ],
                ),
          floatingActionButton: _selectedDestinationIndex == 0
              ? FloatingActionButton(
                  onPressed: _isLoading || _loadError != null
                      ? null
                      : _showBookDialog,
                  tooltip: 'Add book',
                  child: const Icon(Icons.add),
                )
              : null,
        );
      },
    );
  }
}

class _HistoryRecord {
  const _HistoryRecord({required this.message, required this.timestamp});

  final String message;
  final DateTime timestamp;
}

class _DatabaseRequestException implements Exception {
  const _DatabaseRequestException(this.message);

  final String message;
}
