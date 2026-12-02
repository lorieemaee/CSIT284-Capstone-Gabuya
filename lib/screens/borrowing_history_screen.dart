import 'package:flutter/material.dart';

class BorrowingHistoryScreen extends StatelessWidget {
  const BorrowingHistoryScreen({required this.history, super.key});

  final List<String> history;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Borrowing History')),
      body: LayoutBuilder(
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
                    child: history.isEmpty
                        ? const Center(child: Text('No history yet.'))
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: history.length,
                            separatorBuilder: (context, index) =>
                                const Divider(height: 1, indent: 56),
                            itemBuilder: (context, index) => ListTile(
                              leading: const Icon(Icons.bookmark),
                              title: Text(history[index]),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
