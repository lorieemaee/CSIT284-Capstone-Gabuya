import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    required this.totalBooks,
    required this.borrowedBooks,
    required this.overdueBooks,
    required this.statisticsAvailable,
    required this.studentId,
    required this.onSignOut,
    super.key,
  });

  final int totalBooks;
  final int borrowedBooks;
  final int overdueBooks;
  final bool statisticsAvailable;
  final String studentId;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final availableBooks = totalBooks - borrowedBooks;

    return LayoutBuilder(
      builder: (context, constraints) {
        final contentHeight = (constraints.maxHeight - 48)
            .clamp(0.0, double.infinity)
            .toDouble();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: contentHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              const CircleAvatar(
                                radius: 40,
                                child: Icon(Icons.person, size: 44),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Student Member',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const Text('Library Member'),
                              const Divider(height: 32),
                              const Icon(Icons.badge_outlined),
                              const SizedBox(height: 8),
                              Text(
                                'Student ID',
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                              const SizedBox(height: 4),
                              Text(studentId),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 20,
                            horizontal: 8,
                          ),
                          child: Column(
                            children: [
                              Text(
                                'Library overview',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 16),
                              const Divider(height: 1),
                              const SizedBox(height: 16),
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final columns = constraints.maxWidth >= 560
                                      ? 4
                                      : 2;
                                  const spacing = 12.0;
                                  final itemWidth =
                                      (constraints.maxWidth -
                                          spacing * (columns - 1)) /
                                      columns;
                                  final colorScheme = Theme.of(context)
                                      .colorScheme;

                                  return Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: spacing,
                                    runSpacing: 20,
                                    children: [
                                      SizedBox(
                                        width: itemWidth,
                                        child: _ProfileStat(
                                          label: 'Total',
                                          value: totalBooks,
                                          totalBooks: totalBooks,
                                          statisticsAvailable:
                                              statisticsAvailable,
                                          color: colorScheme.primary,
                                        ),
                                      ),
                                      SizedBox(
                                        width: itemWidth,
                                        child: _ProfileStat(
                                          label: 'Available',
                                          value: availableBooks,
                                          totalBooks: totalBooks,
                                          statisticsAvailable:
                                              statisticsAvailable,
                                          color: colorScheme.secondary,
                                        ),
                                      ),
                                      SizedBox(
                                        width: itemWidth,
                                        child: _ProfileStat(
                                          label: 'Borrowed',
                                          value: borrowedBooks,
                                          totalBooks: totalBooks,
                                          statisticsAvailable:
                                              statisticsAvailable,
                                          color: colorScheme.tertiary,
                                        ),
                                      ),
                                      SizedBox(
                                        width: itemWidth,
                                        child: _ProfileStat(
                                          label: 'Overdue',
                                          value: overdueBooks,
                                          totalBooks: totalBooks,
                                          statisticsAvailable:
                                              statisticsAvailable,
                                          color: colorScheme.error,
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: 180,
                        child: OutlinedButton.icon(
                          key: const Key('sign-out-button'),
                          onPressed: onSignOut,
                          icon: const Icon(Icons.logout),
                          label: const Text('Sign out'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.label,
    required this.value,
    required this.totalBooks,
    required this.statisticsAvailable,
    required this.color,
  });

  final String label;
  final int value;
  final int totalBooks;
  final bool statisticsAvailable;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final progress = !statisticsAvailable || totalBooks == 0
        ? 0.0
        : (value / totalBooks).clamp(0.0, 1.0).toDouble();
    final percentage = (progress * 100).round();
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        SizedBox(
          width: 88,
          height: 88,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: progress,
                strokeWidth: 6,
                backgroundColor: colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
              Center(
                child: Text(
                  statisticsAvailable ? '$value' : '—',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        Text(
          statisticsAvailable ? '$percentage% of collection' : 'Unavailable',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
