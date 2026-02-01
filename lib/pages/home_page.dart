import 'package:flutter/material.dart';
import '../database_helper.dart';

class HomePage extends StatefulWidget {
  final VoidCallback? onThemeToggle;

  const HomePage({super.key, this.onThemeToggle});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final dbHelper = DatabaseHelper();
  double totalMoney = 0.0;
  double moneySpent = 0.0;
  List<Map<String, dynamic>> transactions = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final total = await dbHelper.getTotalMoney();
      final spent = await dbHelper.getTotalSpent();
      final txns = await dbHelper.getTransactions();
      final today = DateTime.now();
      setState(() {
        totalMoney = total;
        moneySpent = spent;
        transactions = txns.where((txn) {
          final txnDate = DateTime.parse(txn['date']);
          return txnDate.year == today.year && txnDate.month == today.month && txnDate.day == today.day &&
                 !txn['description'].toString().contains('Group expense:') && !txn['description'].toString().contains('Group expense paid:');
        }).map((txn) => {
          'id': txn['id'],
          'title': txn['description'],
          'amount': txn['amount'],
          'isExpense': txn['type'] == 'expense',
          'date': txn['date'],
        }).toList();
      });
    } catch (e) {
      debugPrint('❌ Error loading data from SQLite: $e');
      setState(() {
        totalMoney = 0.0;
        moneySpent = 0.0;
        transactions = [];
      });
    }
  }

  Future<void> _saveTransaction(String title, double amount, bool isExpense, String category) async {
    try {
      await dbHelper.insertTransaction({
        'description': title,
        'amount': amount,
        'date': DateTime.now().toString(),
        'type': isExpense ? 'expense' : 'income',
        'category': category,
      });
      await _loadData(); // Reload data after saving
    } catch (e) {
      debugPrint('❌ Error saving transaction to SQLite: $e');
    }
  }

  void _setTotalMoney() async {
    double newTotal = totalMoney;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Set Total Money'),
        content: TextField(
          decoration: const InputDecoration(labelText: 'Enter total money'),
          keyboardType: TextInputType.number,
          onChanged: (val) => newTotal = double.tryParse(val) ?? totalMoney,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final user = await dbHelper.getUser(1) ?? {'name': 'User', 'email': 'user@example.com', 'age': 0, 'salary': 0.0, 'initialMoney': 0.0};
                user['initialMoney'] = newTotal;
                if (user['id'] == null) {
                  await dbHelper.insertUser(user);
                } else {
                  await dbHelper.updateUser(1, user);
                }
                await _loadData();
                Navigator.pop(ctx);
              } catch (e) {
                debugPrint('❌ Error saving initial money: $e');
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _addTransaction(String title, double amount, bool isExpense, String category) {
    _saveTransaction(title, amount, isExpense, category);
  }

  Future<void> _deleteTransaction(int id) async {
    try {
      await dbHelper.deleteTransaction(id);
      await _loadData(); // Reload data after deleting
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

  Future<void> _deleteTransactionFromList(int id) async {
    await _deleteTransaction(id);
  }

  void _showAddTransactionDialog() {
    double amount = 0.0;
    bool isExpense = true;
    String category = 'transport';
    String customCategory = '';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) {
          return AlertDialog(
            title: const Text('Add Transaction'),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Is Expense?'),
                    Switch(
                      value: isExpense,
                      onChanged: (val) =>
                          setStateDialog(() => isExpense = val),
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
                onPressed: () {
                  if (amount > 0) {
                    final finalCategory = category == 'add new' ? customCategory : category;
                    _addTransaction(finalCategory, amount, isExpense, finalCategory);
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

  Future<void> _showResetAppDialog() async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset App'),
        content: const Text('Are you sure you want to reset all app data? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                // Delete all transactions
                final txns = await dbHelper.getTransactions();
                for (var txn in txns) {
                  await dbHelper.deleteTransaction(txn['id']);
                }
                // Delete all group expenses
                final expenses = await dbHelper.getGroupExpenses();
                for (var expense in expenses) {
                  await dbHelper.deleteGroupExpense(expense['id']);
                }
                // Delete all loans
                final loans = await dbHelper.getLoans();
                for (var loan in loans) {
                  await dbHelper.deleteLoan(loan['id']);
                }
                // Delete all users
                // Assuming user id is 1 for simplicity, adjust as needed
                await dbHelper.deleteUser(1);

                await _loadData();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('App reset successfully.')),
                );
              } catch (e) {
                debugPrint('❌ Error resetting app data: $e');
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Error resetting app.')),
                );
              }
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BudgetGuru'),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.brightness_6),
            tooltip: 'Toggle Theme',
            onPressed: widget.onThemeToggle,
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.green),
              child: Text('Menu', style: TextStyle(color: Colors.white, fontSize: 24)),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Home'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.pie_chart),
              title: const Text('Stats'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/stats', arguments: {
                  'totalMoney': totalMoney,
                  'moneySpent': moneySpent,
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Profile'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/profile');
              },
            ),
            ListTile(
              leading: const Icon(Icons.group),
              title: const Text('Group Expenses'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/group-expense');
              },
            ),
            ListTile(
              leading: const Icon(Icons.money),
              title: const Text('Loans'),
              onTap: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/loans');
              },
            ),
            ListTile(
              leading: const Icon(Icons.refresh),
              title: const Text('Reset App'),
              onTap: () {
                Navigator.pop(context);
                _showResetAppDialog();
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTransactionDialog,
        child: const Icon(Icons.add),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 10),
            // Total and Spent Cards
            Card(
              color: Colors.green[100],
              child: ListTile(
                title: Text('Total Money', style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.black : null)),
                subtitle: Text('\$${totalMoney.toStringAsFixed(2)}', style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.black : null)),
                trailing: IconButton(
                  icon: const Icon(Icons.edit, color: Colors.green),
                  onPressed: _setTotalMoney,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              color: Colors.red[100],
              child: ListTile(
                title: Text('Money Spent', style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.black : null)),
                subtitle: Text('\$${moneySpent.toStringAsFixed(2)}', style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.black : null)),
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              icon: const Icon(Icons.list),
              label: const Text('View All Transactions'),
              onPressed: () {
                Navigator.pushNamed(context, '/transactions');
              },
            ),
            const SizedBox(height: 20),
            const Text('Today\'s Transactions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            // Today's Transaction List
            Expanded(
              child: transactions.isEmpty
                  ? const Center(
                      child: Text(
                        'No transactions today.\nTap + to add one!',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.builder(
                      itemCount: transactions.length,
                      itemBuilder: (ctx, i) {
                        final tx = transactions[i];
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
          ],
        ),
      ),
    );
  }
}
