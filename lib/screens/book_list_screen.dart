import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../models/book.dart';
import '../services/realtime_database_service.dart';
import '../widgets/book_collection_view.dart';
import '../widgets/book_dialogs.dart';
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
  late final RealtimeDatabaseService _database;
  final List<Book> _books = [];
  final List<String> _history = [];
  final Set<String> _pendingBookIds = {};
  int _selectedDestinationIndex = 0;
  String? _loadError;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _database = RealtimeDatabaseService(httpClient: widget.httpClient);
    unawaited(_loadData());
  }

  @override
  void dispose() {
    _database.close();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final books = await _database.loadBooks();
      final history = await _database.loadHistory();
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
    } on DatabaseRequestException catch (error) {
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
      await _database.updateBorrowStatus(
        book: book,
        isBorrowed: isBorrowed,
        dueDate: dueDate,
      );
      if (!mounted) {
        return;
      }

      setState(() {
        book.isBorrowed = isBorrowed;
        book.dueDate = dueDate;
      });

      try {
        final message = await _database.saveBorrowingHistory(
          book: book,
          isBorrowed: isBorrowed,
          actionTime: actionTime,
        );
        if (mounted) {
          setState(() => _history.insert(0, message));
        }
      } on DatabaseRequestException catch (error) {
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
    } on DatabaseRequestException catch (error) {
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
    final book = await showBookEditorDialog(context, existingBook);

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
      final savedBook = await _database.addBook(book);
      if (!mounted) {
        return;
      }

      setState(() => _books.add(savedBook));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"${savedBook.title}" added to your collection'),
        ),
      );
    } on DatabaseRequestException catch (error) {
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
      await _database.updateBook(currentBook, editedBook);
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
    } on DatabaseRequestException catch (error) {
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
    final shouldDelete = await confirmBookDeletion(context, book);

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
      await _database.deleteBook(book);
      if (!mounted) {
        return;
      }

      setState(() => _books.removeWhere((item) => item.id == book.id));
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('"${book.title}" deleted')));
    } on DatabaseRequestException catch (error) {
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

  Widget _buildBookListContent() {
    return BookCollectionView(
      books: _books,
      pendingBookIds: _pendingBookIds,
      isLoading: _isLoading,
      loadError: _loadError,
      onRetry: _loadData,
      onEdit: _showBookDialog,
      onDelete: _confirmDeleteBook,
      onToggleBorrowStatus: _toggleBorrowStatus,
    );
  }

  @override
  Widget build(BuildContext context) {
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
                    _buildBookListContent(),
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
