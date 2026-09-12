import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/core/utils/date_utils.dart';
import 'package:mindspace/core/widgets/empty_state.dart';
import 'package:mindspace/core/widgets/section_header.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/home/providers/home_provider.dart';
import 'package:mindspace/features/tasks/providers/task_provider.dart';

/// Self-contained home section showing the user's upcoming bills
/// (active payment tasks) with a "Mark paid" action.
class BillsSection extends ConsumerWidget {
  const BillsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bills = ref.watch(upcomingBillsProvider);

    final total = bills.fold<double>(
        0, (sum, b) => sum + (b.amount ?? 0));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Bills',
          trailing: bills.isEmpty
              ? null
              : Text(
                  'R ${_formatMoney(total)}',
                  style: const TextStyle(
                    color: Color(0xFFF4A951),
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
        if (bills.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No bills',
              subtitle: 'Payment tasks you capture will appear here.',
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _BillsList(bills: bills),
          ),
      ],
    );
  }

  static String _formatMoney(double value) {
    final s = value.toStringAsFixed(2);
    final parts = s.split('.');
    final digits = parts[0];
    final buf = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      final fromEnd = digits.length - i;
      if (i > 0 && fromEnd % 3 == 0) buf.write(',');
      buf.write(digits[i]);
    }
    return '$buf.${parts[1]}';
  }
}

class _BillsList extends ConsumerWidget {
  final List<Task> bills;

  const _BillsList({required this.bills});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF12121A),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          for (int i = 0; i < bills.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Colors.white10),
            _BillRow(
              bill: bills[i],
              onMarkPaid: userId == null
                  ? null
                  : () async {
                      final wasMonthly =
                          bills[i].repeat != RepeatRule.none;
                      await ref
                          .read(taskRepositoryProvider)
                          .completeTask(userId, bills[i].id);
                      ref.invalidate(taskListProvider);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              wasMonthly
                                  ? 'Paid — next ${bills[i].repeat.name} bill scheduled'
                                  : 'Paid: ${bills[i].title}',
                            ),
                          ),
                        );
                      }
                    },
              onTap: () => context.push('/tasks/${bills[i].id}'),
            ),
          ],
        ],
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  final Task bill;
  final VoidCallback? onMarkPaid;
  final VoidCallback onTap;

  const _BillRow({
    required this.bill,
    required this.onMarkPaid,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final overdue = bill.dueDate != null && bill.dueDate!.isBefore(now);

    final subtitleParts = <String>[
      if (bill.clientName != null && bill.clientName!.isNotEmpty)
        bill.clientName!,
      if (bill.dueDate != null)
        'Due ${AppDateUtils.formatRelative(bill.dueDate!)}'
      else
        'No due date',
      if (bill.repeat != RepeatRule.none) bill.repeat.name,
    ];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              InkWell(
                onTap: onMarkPaid,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white38),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white38,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleParts.join(' • '),
                      style: TextStyle(
                        color: overdue ? Colors.redAccent : Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (bill.amount != null) ...[
                const SizedBox(width: 8),
                Text(
                  'R ${BillsSection._formatMoney(bill.amount!)}',
                  style: TextStyle(
                    color: overdue ? Colors.redAccent : Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}