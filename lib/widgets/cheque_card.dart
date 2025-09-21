import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ChequeCard extends StatelessWidget {
  final Map<String, dynamic> chq;
  final NumberFormat formatCurrency;
  final bool showBank;
  final String userRole;
  final String paidKey;

  const ChequeCard({
    super.key,
    required this.chq,
    required this.formatCurrency,
    required this.userRole,
    required this.paidKey,
    this.showBank = false,
  });

  @override
  Widget build(BuildContext context) {
    final isPaid = chq[paidKey] == true;
    final date = (chq['date'] as Timestamp).toDate();
    final now = DateTime.now();
    final isOverdue = date.isBefore(now) && !isPaid;
    final isDueSoon = !isOverdue && date.isBefore(now.add(const Duration(days: 7))) && !isPaid;

    return GestureDetector(
      onLongPress: () {
        final details = '''
🏢 Project: ${chq['project']}
📅 Date: ${DateFormat.yMMMd().format(date)}
🔢 Cheque No: ${chq['chequeNo']}
📜 Description: ${chq['description']}
💰 Amount: ${formatCurrency.format(chq['amount'])}
''';
        Clipboard.setData(ClipboardData(text: details));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cheque details copied')),
        );
      },
      child: Card(
        elevation: 3,
        color: isPaid
            ? Colors.green[50]
            : isOverdue
            ? Colors.red[50]
            : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if ((chq['project'] ?? '').toString().isNotEmpty)
                Text('🏢 Project: ${chq['project']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text('📅 Date: ${DateFormat.yMMMd().format(date)}', style: const TextStyle(fontSize: 16)),
              Text('🔢 Cheque No: ${chq['chequeNo']}', style: const TextStyle(fontSize: 16)),
              Text('📜 Description: ${chq['description']}', style: const TextStyle(fontSize: 16)),
              Text('💰 Amount: ${formatCurrency.format(chq['amount'])}', style: const TextStyle(fontSize: 16)),
              if (showBank && (chq['bank'] ?? '').toString().isNotEmpty)
                Text('🏦 Bank: ${chq['bank']}', style: const TextStyle(fontSize: 16)),
              if (isOverdue)
                const Padding(
                  padding: EdgeInsets.only(top: 8.0),
                  child: Text('🔴 Overdue Cheque', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red)),
                ),
              if (isDueSoon)
                const Padding(
                  padding: EdgeInsets.only(top: 8.0),
                  child: Text('⚠️ Due Soon', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.orange)),
                ),
              if (isPaid)
                const Padding(
                  padding: EdgeInsets.only(top: 8.0),
                  child: Text('✅ Paid Cheque', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green)),
                ),
              if (userRole == 'admin')
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () async {
                      try {
                        final docId = chq['id'];
                        final collection = chq['collection'] ?? 'PDC_Cheques';

                        await FirebaseFirestore.instance
                            .collection(collection)
                            .doc(docId)
                            .update({paidKey: !isPaid});

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isPaid ? 'Marked as unpaid' : 'Cheque marked as paid',
                            ),
                          ),
                        );
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    },
                    icon: Icon(
                      isPaid ? Icons.undo : Icons.check_circle_outline,
                      color: isPaid ? Colors.orange : Colors.green,
                    ),
                    label: Text(
                      isPaid ? 'Mark as Unpaid' : 'Mark as Paid',
                      style: TextStyle(color: isPaid ? Colors.orange : Colors.green),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: isPaid ? Colors.orange : Colors.green,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
