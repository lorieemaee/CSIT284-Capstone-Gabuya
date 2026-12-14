import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:capstone_gabuya/main.dart';
import 'package:capstone_gabuya/widgets/book_list_item.dart';

const _testStudentId = 'test-student-24';

Future<(http.Client, List<http.Request>)> _pumpApp(
  WidgetTester tester, {
  Object? books,
  Object? history,
  bool signIn = true,
}) async {
  final requests = <http.Request>[];
  final client = MockClient((request) async {
    requests.add(request);
    final path = request.url.path;

    if (request.method == 'GET' && path == '/books.json') {
      return http.Response(jsonEncode(books), 200);
    }
    if (request.method == 'GET' && path == '/borrowing-history.json') {
      return http.Response(jsonEncode(history), 200);
    }
    if (request.method == 'PUT' && path == '/books.json') {
      return http.Response(request.body, 200);
    }
    if (request.method == 'POST' && path == '/books.json') {
      return http.Response(jsonEncode({'name': 'created-book'}), 200);
    }
    if (request.method == 'POST' && path == '/borrowing-history.json') {
      return http.Response(jsonEncode({'name': 'history-entry'}), 200);
    }
    if (request.method == 'DELETE' && path.startsWith('/books/')) {
      return http.Response('null', 200);
    }
    if (request.method == 'PATCH' && path.startsWith('/books/')) {
      return http.Response('null', 200);
    }
    return http.Response('Not found', 404);
  });

  await tester.pumpWidget(
    BookTrackerApp(httpClient: client, demoStudentId: _testStudentId),
  );
  await tester.pumpAndSettle();
  if (signIn) {
    await tester.enterText(
      find.byKey(const Key('student-id-field')),
      _testStudentId,
    );
    await tester.tap(find.byKey(const Key('sign-in-button')));
    await tester.pumpAndSettle();
  }
  return (client, requests);
}

void main() {
  testWidgets('shows a frosted glass sign-in panel over a soft background', (
    WidgetTester tester,
  ) async {
    final (client, _) = await _pumpApp(tester, signIn: false);
    addTearDown(client.close);

    expect(find.byKey(const Key('login-glass-panel')), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.byType(ImageFiltered), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('only the configured student ID can sign in', (
    WidgetTester tester,
  ) async {
    final (client, requests) = await _pumpApp(tester, signIn: false);
    addTearDown(client.close);

    await tester.enterText(
      find.byKey(const Key('student-id-field')),
      'wrong-student-id',
    );
    await tester.tap(find.byKey(const Key('sign-in-button')));
    await tester.pumpAndSettle();

    expect(find.text('That student ID is not recognized.'), findsOneWidget);
    expect(find.text('Book Borrowing Tracker'), findsOneWidget);
    expect(requests, isEmpty);

    await tester.enterText(
      find.byKey(const Key('student-id-field')),
      _testStudentId,
    );
    await tester.tap(find.byKey(const Key('sign-in-button')));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.account_circle_outlined), findsOneWidget);
    expect(
      requests.any((request) => request.url.path == '/books.json'),
      isTrue,
    );
  });

  testWidgets('requires a title and author before adding a book', (
    WidgetTester tester,
  ) async {
    final (client, _) = await _pumpApp(tester);
    addTearDown(client.close);

    await tester.tap(find.byTooltip('Add book'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a book title'), findsOneWidget);
    expect(find.text('Enter an author'), findsOneWidget);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('adds a book to the collection', (WidgetTester tester) async {
    final (client, requests) = await _pumpApp(tester);
    addTearDown(client.close);

    await tester.tap(find.byTooltip('Add book'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      '  Domain-Driven Design  ',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Eric Evans');
    await tester.tap(find.widgetWithText(FilledButton, 'Add'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).first,
      'Domain-Driven Design',
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(BookListItem),
        matching: find.text('Domain-Driven Design'),
      ),
      findsOneWidget,
    );
    expect(find.text('Author: Eric Evans'), findsOneWidget);
    expect(
      find.text('"Domain-Driven Design" added to your collection'),
      findsOneWidget,
    );
    expect(
      requests.any(
        (request) =>
            request.method == 'POST' && request.url.path == '/books.json',
      ),
      isTrue,
    );
  });

  testWidgets('navigates to borrowing history and back', (
    WidgetTester tester,
  ) async {
    final (client, _) = await _pumpApp(tester);
    addTearDown(client.close);

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();

    expect(find.text('Borrowing History'), findsOneWidget);
    expect(find.text('No history yet.'), findsOneWidget);
    expect(find.byType(Card), findsOneWidget);
    final selectedHistoryItem = find.byKey(
      const Key('compact-navigation-item-1'),
    );
    expect(
      find.descendant(
        of: selectedHistoryItem,
        matching: find.byIcon(Icons.history),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: selectedHistoryItem, matching: find.text('History')),
      findsOneWidget,
    );
    final selectedBackground = tester.widget<AnimatedContainer>(
      find.descendant(
        of: selectedHistoryItem,
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(
      (selectedBackground.decoration! as BoxDecoration).color,
      Theme.of(tester.element(selectedHistoryItem))
          .colorScheme
          .secondaryContainer,
    );

    await tester.tap(find.text('Books'));
    await tester.pumpAndSettle();

    expect(find.text('Book Borrowing Tracker'), findsOneWidget);
    expect(find.byKey(const Key('compact-navigation-item-0')), findsOneWidget);
  });

  testWidgets('opens the sample profile with live library statistics', (
    WidgetTester tester,
  ) async {
    final (client, _) = await _pumpApp(tester);
    addTearDown(client.close);

    await tester.tap(find.byIcon(Icons.account_circle_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Profile'), findsNWidgets(2));
    expect(find.text('Student Member'), findsOneWidget);
    expect(find.text(_testStudentId), findsOneWidget);
    expect(find.text('Library Member'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Borrowed'), findsOneWidget);
    expect(find.text('Available'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNWidgets(4));
    expect(find.text('10'), findsNWidgets(2));
    expect(find.text('0'), findsNWidgets(2));
    final profileCards = find.byType(Card);
    expect(profileCards, findsNWidgets(2));
    final firstCardSize = tester.getSize(profileCards.at(0));
    final secondCardSize = tester.getSize(profileCards.at(1));
    final firstCardLeft = tester.getTopLeft(profileCards.at(0));
    final secondCardLeft = tester.getTopLeft(profileCards.at(1));
    expect(firstCardSize.width, secondCardSize.width);
    expect(firstCardLeft.dx + firstCardSize.width / 2, closeTo(400, 1));
    expect(secondCardLeft.dx + secondCardSize.width / 2, closeTo(400, 1));

    await tester.ensureVisible(find.byKey(const Key('sign-out-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sign-out-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('student-id-field')), findsOneWidget);
  });

  testWidgets('uses a full-row navigation drawer on wide screens', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final (client, _) = await _pumpApp(
      tester,
      history: {
        'entry-1': {
          'message': 'Borrowed "The Hobbit" on 2026-12-12',
          'timestamp': '2026-12-12T10:00:00.000Z',
        },
      },
    );
    addTearDown(client.close);

    expect(find.byType(NavigationDrawer), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Books'), findsOneWidget);
    expect(find.text('Borrowing history'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    await tester.tap(find.text('Borrowing history'));
    await tester.pumpAndSettle();
    expect(find.text('Borrowing History'), findsOneWidget);

    final historyPanel = find.byType(Card);
    final panelSize = tester.getSize(historyPanel);
    final panelTopLeft = tester.getTopLeft(historyPanel);
    final drawerWidth = tester.getSize(find.byType(NavigationDrawer)).width;
    final contentCenterX = (1280 + drawerWidth + 1) / 2;
    expect(panelSize.width, lessThanOrEqualTo(840));
    expect(panelTopLeft.dx + panelSize.width / 2, closeTo(contentCenterX, 1));
    expect(find.text('Borrowed "The Hobbit"'), findsOneWidget);
    expect(find.textContaining('December 12, 2026'), findsOneWidget);
    expect(
      find.descendant(of: historyPanel, matching: find.byIcon(Icons.bookmark)),
      findsOneWidget,
    );
    expect(find.byType(NavigationDrawer), findsOneWidget);

    await tester.tap(find.byIcon(Icons.account_circle_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Student Member'), findsOneWidget);
    expect(find.byType(NavigationDrawer), findsOneWidget);

    await tester.tap(find.text('Books'));
    await tester.pumpAndSettle();
    expect(find.text('Book Borrowing Tracker'), findsOneWidget);
  });

  testWidgets('keeps profile cards centered and bounded on wide screens', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final (client, _) = await _pumpApp(tester);
    addTearDown(client.close);

    await tester.tap(find.byIcon(Icons.account_circle_outlined));
    await tester.pumpAndSettle();

    final profileCards = find.byType(Card);
    expect(profileCards, findsNWidgets(2));
    final drawerWidth = tester.getSize(find.byType(NavigationDrawer)).width;
    final contentCenterX = (1280 + drawerWidth + 1) / 2;
    for (var index = 0; index < 2; index++) {
      final size = tester.getSize(profileCards.at(index));
      final topLeft = tester.getTopLeft(profileCards.at(index));
      expect(size.width, lessThanOrEqualTo(760));
      expect(topLeft.dx + size.width / 2, closeTo(contentCenterX, 1));
    }
  });

  testWidgets('shows the tenth sample book in the collection', (
    WidgetTester tester,
  ) async {
    final (client, _) = await _pumpApp(tester);
    addTearDown(client.close);

    await tester.enterText(
      find.byType(TextField).first,
      'The Lord of the Rings',
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(BookListItem),
        matching: find.text('The Lord of the Rings'),
      ),
      findsOneWidget,
    );
    expect(find.text('Author: J.R.R. Tolkien'), findsOneWidget);
  });

  testWidgets('shows collection totals and book availability badges', (
    WidgetTester tester,
  ) async {
    final dueDay = DateTime.now().add(const Duration(days: 2));
    final dueDate = DateTime(
      dueDay.year,
      dueDay.month,
      dueDay.day,
      12,
    ).toUtc().toIso8601String();
    final (client, _) = await _pumpApp(
      tester,
      books: {
        'available-book': {
          'title': 'Available Book',
          'author': 'Available Author',
          'isBorrowed': false,
          'dueDate': null,
        },
        'borrowed-book': {
          'title': 'Borrowed Book',
          'author': 'Borrowed Author',
          'isBorrowed': true,
          'dueDate': dueDate,
        },
      },
    );
    addTearDown(client.close);

    expect(find.text('Your collection'), findsOneWidget);
    expect(find.text('2 total'), findsOneWidget);
    expect(find.text('1 available'), findsOneWidget);
    expect(find.text('1 borrowed'), findsOneWidget);
    expect(find.byKey(const Key('book-status-available')), findsOneWidget);
    expect(find.byKey(const Key('book-status-borrowed')), findsOneWidget);
    expect(find.text('Due in 2 days'), findsOneWidget);
  });

  testWidgets('shows overdue status and overdue profile statistics', (
    WidgetTester tester,
  ) async {
    final overdueDay = DateTime.now().subtract(const Duration(days: 3));
    final dueDate = DateTime(
      overdueDay.year,
      overdueDay.month,
      overdueDay.day,
      12,
    ).toUtc().toIso8601String();
    final (client, _) = await _pumpApp(
      tester,
      books: {
        'overdue-book': {
          'title': 'Overdue Book',
          'author': 'Library Author',
          'isBorrowed': true,
          'dueDate': dueDate,
        },
      },
    );
    addTearDown(client.close);

    expect(find.text('Overdue by 3 days'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.account_circle_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Overdue'), findsOneWidget);
    expect(find.text('1'), findsNWidgets(3));
  });

  testWidgets('groups borrowing history by date and filters and searches it', (
    WidgetTester tester,
  ) async {
    final (client, _) = await _pumpApp(
      tester,
      history: {
        'entry-1': {
          'message': 'Borrowed "The Hobbit" on 2026-12-12',
          'timestamp': '2026-12-12T10:00:00.000Z',
        },
        'entry-2': {
          'message': 'Returned "Clean Code" on 2026-12-12',
          'timestamp': '2026-12-12T11:00:00.000Z',
        },
        'entry-3': {
          'message': 'Borrowed "1984" on 2026-12-11',
          'timestamp': '2026-12-11T10:00:00.000Z',
        },
      },
    );
    addTearDown(client.close);

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();

    expect(find.textContaining('December 12, 2026'), findsOneWidget);
    expect(find.textContaining('December 11, 2026'), findsOneWidget);
    expect(find.text('Borrowed "The Hobbit"'), findsOneWidget);
    expect(find.text('Returned "Clean Code"'), findsOneWidget);
    expect(find.text('Borrowed "1984"'), findsOneWidget);

    await tester.tap(find.byKey(const Key('history-filter-returned')));
    await tester.pumpAndSettle();
    expect(find.text('Returned "Clean Code"'), findsOneWidget);
    expect(find.text('Borrowed "The Hobbit"'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('history-search-field')),
      'hobbit',
    );
    await tester.pumpAndSettle();
    expect(find.text('No matching activity'), findsOneWidget);
    expect(
      find.text('Try another search or choose a different filter.'),
      findsOneWidget,
    );
  });

  testWidgets('shows helpful guidance when a book search has no matches', (
    WidgetTester tester,
  ) async {
    final (client, _) = await _pumpApp(tester);
    addTearDown(client.close);

    await tester.enterText(find.byType(TextField).first, 'no matching title');
    await tester.pumpAndSettle();

    expect(find.text('No matching books'), findsOneWidget);
    expect(
      find.text('Try another title or author, or clear your search.'),
      findsOneWidget,
    );
  });

  testWidgets('keeps the refreshed collection usable on narrow screens', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final (client, _) = await _pumpApp(tester);
    addTearDown(client.close);

    expect(find.text('Your collection'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sorts books by title in ascending and descending order', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final (client, _) = await _pumpApp(
      tester,
      books: {
        'z-book': {
          'title': 'Zebra',
          'author': 'Author Z',
          'isBorrowed': false,
          'dueDate': null,
        },
        'b-book': {
          'title': 'Beta',
          'author': 'Author B',
          'isBorrowed': false,
          'dueDate': null,
        },
        'a-book': {
          'title': 'Alpha',
          'author': 'Author A',
          'isBorrowed': false,
          'dueDate': null,
        },
      },
    );
    addTearDown(client.close);

    double titleTop(String title) => tester.getTopLeft(find.text(title)).dy;

    expect(titleTop('Alpha'), lessThan(titleTop('Beta')));
    expect(titleTop('Beta'), lessThan(titleTop('Zebra')));
    expect(find.text('A-Z'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sort-order-button')));
    await tester.pumpAndSettle();

    expect(titleTop('Zebra'), lessThan(titleTop('Beta')));
    expect(titleTop('Beta'), lessThan(titleTop('Alpha')));
    expect(find.text('Z-A'), findsOneWidget);
  });

  testWidgets('seeds sample books only when the database is empty', (
    WidgetTester tester,
  ) async {
    final (client, requests) = await _pumpApp(tester);
    addTearDown(client.close);

    final seedRequest = requests.singleWhere(
      (request) => request.method == 'PUT' && request.url.path == '/books.json',
    );
    final seededBooks = jsonDecode(seedRequest.body) as Map<String, dynamic>;
    expect(seededBooks, hasLength(10));
  });

  testWidgets('does not overwrite books already in the database', (
    WidgetTester tester,
  ) async {
    final (client, requests) = await _pumpApp(
      tester,
      books: {
        'stored-book': {
          'title': 'Stored Book',
          'author': 'Database Author',
          'isBorrowed': false,
          'dueDate': null,
        },
      },
    );
    addTearDown(client.close);

    expect(find.text('Stored Book'), findsOneWidget);
    expect(
      requests.any(
        (request) =>
            request.method == 'PUT' && request.url.path == '/books.json',
      ),
      isFalse,
    );
  });

  testWidgets('loads Firebase array data and skips empty slots', (
    WidgetTester tester,
  ) async {
    final (client, requests) = await _pumpApp(
      tester,
      books: [
        null,
        {
          'title': 'Array Book',
          'author': 'Database Author',
          'isBorrowed': false,
          'dueDate': null,
        },
      ],
    );
    addTearDown(client.close);

    expect(find.text('Array Book'), findsOneWidget);
    expect(
      requests.any(
        (request) =>
            request.method == 'PUT' && request.url.path == '/books.json',
      ),
      isFalse,
    );
  });

  testWidgets('persists borrowing status and history', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final (client, requests) = await _pumpApp(tester);
    addTearDown(client.close);

    final flutterBook = find.ancestor(
      of: find.text('Flutter in Action'),
      matching: find.byType(BookListItem),
    );
    await tester.tap(
      find.descendant(
        of: flutterBook,
        matching: find.widgetWithText(ElevatedButton, 'Borrow'),
      ),
    );
    await tester.pumpAndSettle();

    final updateRequest = requests.singleWhere(
      (request) =>
          request.method == 'PATCH' &&
          request.url.path == '/books/sample-1.json',
    );
    final update = jsonDecode(updateRequest.body) as Map<String, dynamic>;
    expect(update['isBorrowed'], isTrue);
    expect(update['dueDate'], isA<String>());

    final historyRequest = requests.singleWhere(
      (request) =>
          request.method == 'POST' &&
          request.url.path == '/borrowing-history.json',
    );
    final event = jsonDecode(historyRequest.body) as Map<String, dynamic>;
    expect(
      event['message'],
      matches(
        RegExp(r'^Borrowed "Flutter in Action" on [A-Z][a-z]+ \d{1,2}, \d{4}$'),
      ),
    );
  });

  testWidgets('returning a book clears its due date in the database', (
    WidgetTester tester,
  ) async {
    final (client, requests) = await _pumpApp(
      tester,
      books: {
        'stored-book': {
          'title': 'Stored Book',
          'author': 'Database Author',
          'isBorrowed': true,
          'dueDate': '2026-12-09T12:00:00.000Z',
        },
      },
    );
    addTearDown(client.close);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Return'));
    await tester.pumpAndSettle();

    final updateRequest = requests.singleWhere(
      (request) =>
          request.method == 'PATCH' &&
          request.url.path == '/books/stored-book.json',
    );
    final update = jsonDecode(updateRequest.body) as Map<String, dynamic>;
    expect(update['isBorrowed'], isFalse);
    expect(update['dueDate'], isNull);
  });

  testWidgets('editing a book updates its database record', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final (client, requests) = await _pumpApp(tester);
    addTearDown(client.close);

    final flutterBook = find.ancestor(
      of: find.text('Flutter in Action'),
      matching: find.byType(BookListItem),
    );
    await tester.tap(
      find.descendant(
        of: flutterBook,
        matching: find.byTooltip('Book options'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Updated Title');
    await tester.enterText(find.byType(TextFormField).at(1), 'Updated Author');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    final updateRequest = requests.singleWhere(
      (request) =>
          request.method == 'PATCH' &&
          request.url.path == '/books/sample-1.json',
    );
    final update = jsonDecode(updateRequest.body) as Map<String, dynamic>;
    expect(update['title'], 'Updated Title');
    expect(update['author'], 'Updated Author');
    await tester.enterText(find.byType(TextField).first, 'Updated Title');
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BookListItem),
        matching: find.text('Updated Title'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('deleting a book removes its database record', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final (client, requests) = await _pumpApp(tester);
    addTearDown(client.close);

    final flutterBook = find.ancestor(
      of: find.text('Flutter in Action'),
      matching: find.byType(BookListItem),
    );
    await tester.tap(
      find.descendant(
        of: flutterBook,
        matching: find.byTooltip('Book options'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(
      requests.any(
        (request) =>
            request.method == 'DELETE' &&
            request.url.path == '/books/sample-1.json',
      ),
      isTrue,
    );
    expect(find.text('Flutter in Action'), findsNothing);
  });
}
