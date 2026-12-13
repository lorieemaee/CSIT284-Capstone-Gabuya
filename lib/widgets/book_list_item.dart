import 'package:flutter/material.dart';

import '../models/book.dart';

class BookListItem extends StatelessWidget {
  const BookListItem({
    required this.book,
    required this.onToggleBorrowStatus,
    required this.onEdit,
    required this.onDelete,
    this.isUpdating = false,
    super.key,
  });

  final Book book;
  final VoidCallback onToggleBorrowStatus;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool isUpdating;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            Icons.menu_book_rounded,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(
          book.title,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Author: ${book.author}'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _BookStatusBadge(isBorrowed: book.isBorrowed),
                if (book.isBorrowed && book.dueDate != null)
                  _DueDateBadge(dueDate: book.dueDate!),
              ],
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PopupMenuButton<String>(
              tooltip: 'Book options',
              enabled: !isUpdating,
              onSelected: (value) {
                if (value == 'edit') {
                  onEdit();
                } else if (value == 'delete') {
                  onDelete();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: book.isBorrowed
                    ? colorScheme.secondaryContainer
                    : colorScheme.primary,
                foregroundColor: book.isBorrowed
                    ? colorScheme.onSecondaryContainer
                    : colorScheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: isUpdating ? null : onToggleBorrowStatus,
              child: isUpdating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(book.isBorrowed ? 'Return' : 'Borrow'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookStatusBadge extends StatelessWidget {
  const _BookStatusBadge({required this.isBorrowed});

  final bool isBorrowed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Chip(
      key: Key(isBorrowed ? 'book-status-borrowed' : 'book-status-available'),
      visualDensity: VisualDensity.compact,
      avatar: Icon(
        isBorrowed ? Icons.bookmark_added_outlined : Icons.check_circle_outline,
        size: 16,
      ),
      label: Text(isBorrowed ? 'Borrowed' : 'Available'),
      backgroundColor: isBorrowed
          ? colorScheme.surfaceContainerHighest
          : colorScheme.primaryContainer,
      side: BorderSide.none,
      labelStyle: TextStyle(
        color: isBorrowed
            ? colorScheme.onSurfaceVariant
            : colorScheme.onPrimaryContainer,
      ),
    );
  }
}

class _DueDateBadge extends StatelessWidget {
  const _DueDateBadge({required this.dueDate});

  final DateTime dueDate;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final formattedDate = dueDate.toLocal().toString().split(' ')[0];

    return Chip(
      visualDensity: VisualDensity.compact,
      avatar: Icon(
        Icons.event_outlined,
        size: 16,
        color: colorScheme.onSurfaceVariant,
      ),
      label: Text('Due $formattedDate'),
      backgroundColor: colorScheme.surfaceContainerLow,
      side: BorderSide.none,
      labelStyle: TextStyle(color: colorScheme.onSurfaceVariant),
    );
  }
}
