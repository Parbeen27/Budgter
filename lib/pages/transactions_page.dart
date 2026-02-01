import 'package:flutter/material.dart';
import '../database_helper.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> transactions = [];
  List<Map<String, dynamic>> filteredTransactions = [];
  String selectedCategory = 'All';
  DateTime? selectedDate;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    try {
      final txns = await dbHelper.getTransactions();
      setState(() {
        transactions = txns.where((txn) => txn['member'] == 'Me' || txn['member'] == null).map((txn) => {
          'id': txn['id'],
          'title': txn['description'],
          'amount': txn['amount'],
          'isExpense': txn['type'] == 'expense',
          'date': txn['date'],
          'category': txn['category'],
        }).toList();
        _applyFilters();
      });
    } catch (e) {
      debugPrint('❌ Error loading transactions: $e');
      setState(() {
        transactions = [];
        filteredTransactions = [];
      });
    }
  }

  void _applyFilters() {
    setState(() {
      filteredTransactions = transactions.where((txn) {
        bool categoryMatch = selectedCategory == 'All' || txn['category'] == selectedCategory;
        bool dateMatch = selectedDate == null || DateTime.parse(txn['date']).toLocal().day == selectedDate!.day &&
            DateTime.parse(txn['date']).toLocal().month == selectedDate!.month &&
            DateTime.parse(txn['date']).toLocal().year == selectedDate!.year;
        return categoryMatch && dateMatch;
      }).toList();
    });
  }

  Future<void> _deleteTransaction(int id) async {
    try {
      await dbHelper.deleteTransaction(id);
      await _loadTransactions();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction deleted successfully.')),
      );
    } catch (e) {
      debugPrint('❌ Error deleting transaction: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error deleting transaction.')),
      );
    }
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Filter Transactions'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButton<String>(
                value: selectedCategory,
                items: ['All', 'transport', 'food', 'electricity bill'].map((cat) => DropdownMenuItem(value: cat, child: Text(cat))).toList(),
                onChanged: (val) => setStateDialog(() => selectedCategory = val!),
                hint: const Text('Select Category'),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    setStateDialog(() => selectedDate = picked);
                  }
                },
                child: Text(selectedDate == null ? 'Select Date' : 'Date: ${selectedDate!.toLocal().toString().split(' ')[0]}'),
              ),
              if (selectedDate != null)
                TextButton(
                  onPressed: () => setStateDialog(() => selectedDate = null),
                  child: const Text('Clear Date'),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                _applyFilters();
                Navigator.pop(ctx);
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Transactions'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: transactions.isEmpty
            ? const Center(
                child: Text(
                  'No transactions yet.',
                  textAlign: TextAlign.center,
                ),
              )
            : ListView.builder(
                itemCount: filteredTransactions.length,
                itemBuilder: (ctx, i) {
                  final tx = filteredTransactions[i];
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        tx['isExpense']
                            ? Icons.remove_circle
                            : Icons.add_circle,
                        color: tx['isExpense']
                            ? Colors.red
                            : Colors.green,
                      ),
                      title: Text(tx['title']),
                      subtitle: Text(tx['date']),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${tx['isExpense'] ? '-' : '+'}\$${tx['amount'].toStringAsFixed(2)}',
                            style: TextStyle(
                              color: tx['isExpense']
                                  ? Colors.red
                                  : Colors.green,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteTransaction(tx['id']),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
