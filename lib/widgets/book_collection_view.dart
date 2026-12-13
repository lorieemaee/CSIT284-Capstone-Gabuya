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

    final borrowedCount = widget.books.where((book) => book.isBorrowed).length;
    final availableCount = widget.books.length - borrowedCount;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Align(
            alignment: Alignment.center,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your collection',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      _CollectionSummaryItem(
                        icon: Icons.library_books_outlined,
                        count: widget.books.length,
                        label: 'total',
                      ),
                      _CollectionSummaryItem(
                        icon: Icons.check_circle_outline,
                        count: availableCount,
                        label: 'available',
                      ),
                      _CollectionSummaryItem(
                        icon: Icons.bookmark_added_outlined,
                        count: borrowedCount,
                        label: 'borrowed',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: const InputDecoration(
                            labelText: 'Search books or authors',
                            prefixIcon: Icon(Icons.search),
                          ),
                          onChanged: (value) =>
                              setState(() => _searchQuery = value),
                        ),
                      ),
                      const SizedBox(width: 10),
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
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: filteredBooks.isEmpty
              ? _CollectionEmptyState(hasBooks: widget.books.isNotEmpty)
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: filteredBooks.length,
                  itemBuilder: (context, index) {
                    final book = filteredBooks[index];
                    return Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 980),
                        child: BookListItem(
                          book: book,
                          isUpdating: widget.pendingBookIds.contains(book.id),
                          onEdit: () => widget.onEdit(book),
                          onDelete: () => widget.onDelete(book),
                          onToggleBorrowStatus: () =>
                              widget.onToggleBorrowStatus(book),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _CollectionSummaryItem extends StatelessWidget {
  const _CollectionSummaryItem({
    required this.icon,
    required this.count,
    required this.label,
  });

  final IconData icon;
  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: colorScheme.primary),
        const SizedBox(width: 5),
        Text.rich(
          TextSpan(
            style: Theme.of(context).textTheme.bodyMedium,
            children: [
              TextSpan(
                text: '$count ',
                style: TextStyle(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextSpan(
                text: label,
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CollectionEmptyState extends StatelessWidget {
  const _CollectionEmptyState({required this.hasBooks});

  final bool hasBooks;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasBooks ? Icons.search_off_rounded : Icons.menu_book_outlined,
              size: 44,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              hasBooks ? 'No matching books' : 'No books in your collection',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              hasBooks
                  ? 'Try another title or author, or clear your search.'
                  : 'Add a book to get your library started.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
