import 'package:flutter/material.dart';
import '../database_helper.dart';

class LoanPage extends StatefulWidget {
  const LoanPage({super.key});

  @override
  State<LoanPage> createState() => _LoanPageState();
}

class _LoanPageState extends State<LoanPage> {
  final dbHelper = DatabaseHelper();
  List<Map<String, dynamic>> loans = [];

  @override
  void initState() {
    super.initState();
    _loadLoans();
  }

  Future<void> _loadLoans() async {
    try {
      final savedLoans = await dbHelper.getLoans(); // Assuming getLoans method exists
      setState(() {
        loans = savedLoans;
      });
    } catch (e) {
      debugPrint('❌ Error loading loans: $e');
      setState(() {
        loans = [];
      });
    }
  }

  void _showAddLoanDialog() {
    String person = '';
    double amount = 0.0;
    DateTime dueDate = DateTime.now().add(const Duration(days: 30));

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) {
          return AlertDialog(
            title: const Text('Add Loan'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person_add, color: Colors.green),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(labelText: 'Person Name'),
                        onChanged: (val) => person = val,
                      ),
                    ),
                  ],
                ),
                TextField(
                  decoration: const InputDecoration(labelText: 'Amount'),
                  keyboardType: TextInputType.number,
                  onChanged: (val) => amount = double.tryParse(val) ?? 0.0,
                ),
                Row(
                  children: [
                    const Text('Due Date: '),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: dueDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) {
                          setStateDialog(() => dueDate = picked);
                        }
                      },
                      child: Text('${dueDate.month}/${dueDate.day}/${dueDate.year}'),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (person.isNotEmpty && amount > 0) {
                    await _addLoan(person, amount, dueDate);
                    Navigator.pop(ctx);
                  }
                },
                child: const Text('Add'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _addLoan(String person, double amount, DateTime dueDate) async {
    try {
      await dbHelper.insertLoan({
        'person': person,
        'amount': amount,
        'dueDate': dueDate.toString(),
        'date': DateTime.now().toString(),
      });
      await _loadLoans();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Loan added successfully.')),
      );
    } catch (e) {
      debugPrint('❌ Error adding loan: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error adding loan.')),
      );
    }
  }

  Future<void> _deleteLoan(int id) async {
    try {
      await dbHelper.deleteLoan(id);
      await _loadLoans();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Loan deleted successfully.')),
      );
    } catch (e) {
      debugPrint('❌ Error deleting loan: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error deleting loan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Loans'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddLoanDialog,
        child: const Icon(Icons.add),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text('Loans Given', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Expanded(
              child: loans.isEmpty
                  ? const Center(child: Text('No loans yet.'))
                  : ListView.builder(
                      itemCount: loans.length,
                      itemBuilder: (ctx, i) {
                        final loan = loans[i];
                        final dueDate = DateTime.parse(loan['dueDate']);
                        final isOverdue = dueDate.isBefore(DateTime.now());
                        return Card(
                          child: ListTile(
                            title: Text('${loan['person']} - \$${loan['amount'].toStringAsFixed(2)}'),
                            subtitle: Text('Due: ${dueDate.month}/${dueDate.day}/${dueDate.year}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isOverdue)
                                  const Icon(Icons.warning, color: Colors.red),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => _deleteLoan(loan['id']),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
