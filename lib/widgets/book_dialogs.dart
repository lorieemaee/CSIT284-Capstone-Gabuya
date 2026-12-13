import 'package:flutter/material.dart';

import '../models/book.dart';

Future<Book?> showBookEditorDialog(
  BuildContext context, [
  Book? existingBook,
]) async {
  final formKey = GlobalKey<FormState>();
  var title = existingBook?.title ?? '';
  var author = existingBook?.author ?? '';

  return showDialog<Book>(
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
}

Future<bool> confirmBookDeletion(BuildContext context, Book book) async {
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

  return shouldDelete ?? false;
}
