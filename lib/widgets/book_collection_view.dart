import 'package:flutter/material.dart';

import '../models/book.dart';
import 'book_list_item.dart';

class BookCollectionView extends StatefulWidget {
  const BookCollectionView({
    required this.books,
    required this.pendingBookIds,
    required this.isLoading,
    required this.loadError,
    required this.onRetry,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleBorrowStatus,
    super.key,
  });

  final List<Book> books;
  final Set<String> pendingBookIds;
  final bool isLoading;
  final String? loadError;
  final VoidCallback onRetry;
  final ValueChanged<Book> onEdit;
  final ValueChanged<Book> onDelete;
  final ValueChanged<Book> onToggleBorrowStatus;

  @override
  State<BookCollectionView> createState() => _BookCollectionViewState();
}

class _BookCollectionViewState extends State<BookCollectionView> {
  String _searchQuery = '';
  bool _isTitleAscending = true;

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (widget.loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Could not load books: ${widget.loadError}'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: widget.onRetry,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final filteredBooks = widget.books.where((book) {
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
                  onChanged: (value) => setState(() => _searchQuery = value),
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
                      isUpdating: widget.pendingBookIds.contains(book.id),
                      onEdit: () => widget.onEdit(book),
                      onDelete: () => widget.onDelete(book),
                      onToggleBorrowStatus: () =>
                          widget.onToggleBorrowStatus(book),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
