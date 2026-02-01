import 'package:flutter/material.dart';
import '../database_helper.dart';

class GroupExpensePage extends StatefulWidget {
  const GroupExpensePage({super.key});

  @override
  State<GroupExpensePage> createState() => _GroupExpensePageState();
}

class _GroupExpensePageState extends State<GroupExpensePage> {
  final dbHelper = DatabaseHelper();
  List<String> members = [];
  List<Map<String, dynamic>> expenses = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      // For simplicity, members are stored as a single entry in the database
      // In a real app, you might have a separate table for members
      final user = await dbHelper.getUser(1);
      if (user != null) {
        members = (user['groupMembers'] as String?)?.split(',') ?? [];
      } else {
        // Create default user if not exists
        await dbHelper.insertUser({'name': 'User', 'email': 'user@example.com', 'age': 0, 'salary': 0.0, 'initialMoney': 0.0, 'groupMembers': ''});
      }
      // Always include "Me" as a permanent member
      if (!members.contains('Me')) {
        members.insert(0, 'Me');
      }
      final savedExpenses = await dbHelper.getGroupExpenses();
      setState(() {
        expenses = savedExpenses;
      });
      // Save members to persist "Me" if not already
      await _saveData();
    } catch (e) {
      debugPrint('❌ Error loading group data: $e');
      setState(() {
        members = ['Me'];
        expenses = [];
      });
    }
    debugPrint('Loaded members: $members');
    debugPrint('Loaded expenses: $expenses');
  }

  Future<void> _saveData() async {
    try {
      // Save members in user table
      final user = await dbHelper.getUser(1) ?? {};
      user['groupMembers'] = members.join(',');
      if (user['id'] == null) {
        await dbHelper.insertUser(user);
      } else {
        await dbHelper.updateUser(1, user);
      }
      debugPrint('Saved members: $members');
      debugPrint('Saved expenses: $expenses');
    } catch (e) {
      debugPrint('❌ Error saving group data: $e');
    }
  }

  void _addMember(String name) {
    if (name.isNotEmpty && !members.contains(name)) {
      setState(() {
        members.add(name);
      });
      _saveData();
    }
  }

  void _removeMember(String name) {
    if (name != 'Me') {
      setState(() {
        members.remove(name);
      });
      _saveData();
    }
  }

  void _showAddMemberDialog() {
    String name = '';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Member'),
        content: TextField(
          decoration: const InputDecoration(labelText: 'Member Name'),
          onChanged: (val) => name = val,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _addMember(name);
              Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _addExpense(String category, double amount, String paidBy, List<String> splitAmong) async {
    if (category.isNotEmpty && amount > 0 && members.contains(paidBy) && splitAmong.isNotEmpty) {
      try {
        // Split amount equally among members
        double share = amount / splitAmong.length;

        // Add expense transactions for each member (only the shares, no income for paidBy)
        for (String member in splitAmong) {
          await dbHelper.insertTransaction({
            'description': 'Group expense: $category',
            'amount': share,
            'date': DateTime.now().toString(),
            'type': 'expense',
            'category': category,
            'member': member,
          });
        }

        // Add group expense record
        await dbHelper.insertGroupExpense({
          'description': category,
          'amount': amount,
          'members': splitAmong.join(','),
          'paidBy': paidBy,
          'date': DateTime.now().toString(),
        });

        // Reload data to refresh members and expenses
        await _loadData();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Expense added successfully.')),
        );
      } catch (e) {
        debugPrint('❌ Error adding expense: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error adding expense.')),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields correctly.')),
      );
    }
  }

  Future<void> _deleteExpense(int id) async {
    try {
      await dbHelper.deleteGroupExpense(id);
      await _loadData();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Expense deleted successfully.')),
      );
    } catch (e) {
      debugPrint('❌ Error deleting expense: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error deleting expense.')),
      );
    }
  }

  void _showAddExpenseDialog() {
    String category = 'transport';
    String customCategory = '';
    double amount = 0.0;
    String paidBy = members.isNotEmpty ? members.first : '';
    List<String> splitAmong = List.from(members);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) {
          return AlertDialog(
            title: const Text('Add Expense'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(value: 'transport', child: Text('Transport')),
                    DropdownMenuItem(value: 'food', child: Text('Food')),
                    DropdownMenuItem(value: 'electricity bill', child: Text('Electricity Bill')),
                    DropdownMenuItem(value: 'add new', child: Text('Add New Category')),
                  ],
                  onChanged: (val) => setStateDialog(() => category = val!),
                ),
                if (category == 'add new')
                  TextField(
                    decoration: const InputDecoration(labelText: 'Custom Category'),
                    onChanged: (val) => customCategory = val,
                  ),
                TextField(
                  decoration: const InputDecoration(labelText: 'Amount'),
                  keyboardType: TextInputType.number,
                  onChanged: (val) => amount = double.tryParse(val) ?? 0.0,
                ),
                DropdownButton<String>(
                  value: paidBy,
                  items: members.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                  onChanged: (val) => setStateDialog(() => paidBy = val!),
                  hint: const Text('Who paid?'),
                ),
                const Text('Split among:'),
                Wrap(
                  children: members.map((m) => FilterChip(
                    label: Text(m),
                    selected: splitAmong.contains(m),
                    onSelected: (selected) {
                      setStateDialog(() {
                        if (selected) {
                          splitAmong.add(m);
                        } else {
                          splitAmong.remove(m);
                        }
                      });
                    },
                  )).toList(),
                ),
                Text('Selected members: ${splitAmong.join(', ')}'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final finalCategory = category == 'add new' ? customCategory : category;
                  await _addExpense(finalCategory, amount, paidBy, splitAmong);
                  Navigator.pop(ctx);
                },
                child: const Text('Add'),
              ),
            ],
          );
        },
      ),
    );
  }

  Map<String, double> _calculateBalances() {
    Map<String, double> balances = {for (var m in members) m: 0.0};
    for (var exp in expenses) {
      List<String> splitAmong = (exp['members'] as String).split(',');
      double share = exp['amount'] / splitAmong.length;
      balances[exp['paidBy']] = (balances[exp['paidBy']] ?? 0) + exp['amount'];
      for (var m in splitAmong) {
        balances[m] = (balances[m] ?? 0) - share;
      }
    }
    return balances;
  }

  @override
  Widget build(BuildContext context) {
    final balances = _calculateBalances();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Expenses'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddExpenseDialog,
        child: const Icon(Icons.add),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Members', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: _showAddMemberDialog,
                ),
              ],
            ),
            Wrap(
              children: members.map((m) => Chip(
                label: Text(m),
                deleteIcon: m == 'Me' ? null : const Icon(Icons.delete),
                onDeleted: m == 'Me' ? null : () => _removeMember(m),
              )).toList(),
            ),
            const SizedBox(height: 20),
            const Text('Expenses', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Expanded(
              child: expenses.isEmpty
                  ? const Center(child: Text('No expenses yet.'))
                  : ListView.builder(
                      itemCount: expenses.length,
                      itemBuilder: (ctx, i) {
                        final exp = expenses[i];
                        final splitMembers = exp['members'].split(',');
                        final share = exp['amount'] / splitMembers.length;
                        return Card(
                          child: ExpansionTile(
                            title: Text(exp['description']),
                            subtitle: Text('Total: \$${exp['amount'].toStringAsFixed(2)} | Paid by: ${exp['paidBy']}'),
                            children: splitMembers.map<Widget>((member) {
                              return ListTile(
                                leading: const Icon(Icons.person),
                                title: Text(member),
                                subtitle: Text('Owes ${exp['paidBy']}: \$${share.toStringAsFixed(2)}'),
                              );
                            }).toList(),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteExpense(exp['id']),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 20),
            const Text('Balances', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Expanded(
              child: ListView(
                children: balances.entries.map((e) => ListTile(
                  title: Text(e.key),
                  trailing: Text('\$${e.value.toStringAsFixed(2)}', style: TextStyle(color: e.value >= 0 ? Colors.green : Colors.red)),
                )).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
