import 'package:flutter/material.dart';

import '../models/borrowing_history_entry.dart';

class BorrowingHistoryScreen extends StatefulWidget {
  const BorrowingHistoryScreen({required this.history, super.key});

  final List<BorrowingHistoryEntry> history;

  @override
  State<BorrowingHistoryScreen> createState() => _BorrowingHistoryScreenState();
}

class _BorrowingHistoryScreenState extends State<BorrowingHistoryScreen> {
  final _searchController = TextEditingController();
  _HistoryFilter _filter = _HistoryFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final panelHeight = (constraints.maxHeight - 32)
            .clamp(0.0, 680.0)
            .toDouble();

        return Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 840),
              child: SizedBox(
                width: double.infinity,
                height: panelHeight,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: widget.history.isEmpty
                      ? const _HistoryEmptyState(
                          title: 'No history yet.',
                          message:
                              'Borrow or return a book to see activity here.',
                          icon: Icons.history_rounded,
                        )
                      : _buildHistoryContent(context),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHistoryContent(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filteredHistory = widget.history.where((entry) {
      final matchesQuery = entry.message.toLowerCase().contains(query);
      final action = entry.message.toLowerCase();
      final matchesFilter = switch (_filter) {
        _HistoryFilter.all => true,
        _HistoryFilter.borrowed => action.startsWith('borrowed '),
        _HistoryFilter.returned => action.startsWith('returned '),
      };
      return matchesQuery && matchesFilter;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            key: const Key('history-search-field'),
            controller: _searchController,
            decoration: InputDecoration(
              labelText: 'Search borrowing history',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear),
                    ),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            children: [
              _buildFilterChip('All', _HistoryFilter.all),
              _buildFilterChip('Borrowed', _HistoryFilter.borrowed),
              _buildFilterChip('Returned', _HistoryFilter.returned),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filteredHistory.isEmpty
              ? const _HistoryEmptyState(
                  title: 'No matching activity',
                  message: 'Try another search or choose a different filter.',
                  icon: Icons.search_off_rounded,
                )
              : _buildGroupedHistory(context, filteredHistory),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, _HistoryFilter filter) {
    return ChoiceChip(
      key: Key('history-filter-${filter.name}'),
      label: Text(label),
      selected: _filter == filter,
      onSelected: (_) => setState(() => _filter = filter),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildGroupedHistory(
    BuildContext context,
    List<BorrowingHistoryEntry> entries,
  ) {
    final groupedEntries = <DateTime, List<BorrowingHistoryEntry>>{};
    for (final entry in entries) {
      final day = DateUtils.dateOnly(entry.timestamp.toLocal());
      groupedEntries.putIfAbsent(day, () => []).add(entry);
    }

    final rows = <_HistoryRow>[];
    for (final group in groupedEntries.entries) {
      rows.add(_HistoryRow.date(group.key));
      rows.addAll(group.value.map(_HistoryRow.entry));
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      itemCount: rows.length,
      separatorBuilder: (context, index) =>
          const Divider(height: 1, indent: 56),
      itemBuilder: (context, index) {
        final row = rows[index];
        final date = row.date;
        if (date != null) {
          return Padding(
            key: ValueKey('history-date-${date.toIso8601String()}'),
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
            child: Text(
              _formatDateHeading(date),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        }

        final entry = row.entry!;
        return ListTile(
          key: ValueKey(
            'history-entry-${entry.timestamp.toIso8601String()}-${entry.message}',
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 2,
          ),
          leading: CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
            child: const Icon(Icons.bookmark),
          ),
          title: Text(
            _formatAction(entry.message),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          subtitle: Text(
            MaterialLocalizations.of(context).formatTimeOfDay(
              TimeOfDay.fromDateTime(entry.timestamp.toLocal()),
            ),
          ),
        );
      },
    );
  }

  String _formatDateHeading(DateTime date) {
    final today = DateUtils.dateOnly(DateTime.now());
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final dateText = '${_monthNames[date.month - 1]} ${date.day}, ${date.year}';

    if (DateUtils.isSameDay(date, today)) {
      return 'Today · $dateText';
    }
    if (DateUtils.isSameDay(date, yesterday)) {
      return 'Yesterday · $dateText';
    }
    return dateText;
  }

  String _formatAction(String message) {
    final match = RegExp(
      r'^(Borrowed|Returned)\s+(.+)\s+on\s+'
      r'(?:[A-Za-z]+\s+\d{1,2},\s+\d{4}|\d{4}-\d{2}-\d{2})$',
    ).firstMatch(message);
    if (match == null) {
      return message;
    }
    return '${match.group(1)} ${match.group(2)}';
  }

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
}

enum _HistoryFilter { all, borrowed, returned }

class _HistoryRow {
  const _HistoryRow.date(this.date) : entry = null;
  const _HistoryRow.entry(this.entry) : date = null;

  final DateTime? date;
  final BorrowingHistoryEntry? entry;
}

class _HistoryEmptyState extends StatelessWidget {
  const _HistoryEmptyState({
    required this.title,
    required this.message,
    required this.icon,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: colorScheme.primary),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 6),
            Text(
              message,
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
