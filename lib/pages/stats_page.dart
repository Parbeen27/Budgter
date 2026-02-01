import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../widgets/custom_app_bar.dart';
import '../database_helper.dart';

class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  Future<Map<String, double>> _getCategoryTotals() async {
    final dbHelper = DatabaseHelper();
    final transactions = await dbHelper.getTransactions();
    final categoryTotals = <String, double>{};
    for (final txn in transactions) {
      if (txn['type'] == 'expense' && (txn['member'] == 'Me' || txn['member'] == null)) {
        final category = txn['category'] ?? 'other';
        categoryTotals[category] = (categoryTotals[category] ?? 0) + txn['amount'];
      }
    }
    return categoryTotals;
  }

  @override
  Widget build(BuildContext context) {
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    final totalMoney = args?['totalMoney'] ?? 0.0;
    final moneySpent = args?['moneySpent'] ?? 0.0;
    final remaining = totalMoney - moneySpent;
    final total = totalMoney;

    return Scaffold(
      appBar: CustomAppBar(
        title: 'Spending Statistics',
        onThemeToggle: () {
          // Theme toggle handled by parent
        },
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: total == 0
              ? const Text(
                  'No data available.\nAdd your total money and transactions first.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.black54),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Spending Overview',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 250,
                      child: PieChart(
                        PieChartData(
                          centerSpaceRadius: 40,
                          sectionsSpace: 2,
                          sections: [
                            if (remaining > 0)
                              PieChartSectionData(
                                color: Colors.green,
                                value: remaining,
                                title:
                                    'Remaining\n${((remaining / total) * 100).toStringAsFixed(1)}%',
                                radius: 80,
                                titleStyle: const TextStyle(
                                    fontSize: 12, color: Colors.white),
                              ),
                            if (moneySpent > 0)
                              PieChartSectionData(
                                color: remaining >= 0 ? Colors.redAccent : Colors.orange,
                                value: moneySpent,
                                title:
                                    remaining >= 0 ? 'Spent\n${((moneySpent / total) * 100).toStringAsFixed(1)}%' : 'Overspent\n${((moneySpent / total) * 100).toStringAsFixed(1)}%',
                                radius: 80,
                                titleStyle: const TextStyle(
                                    fontSize: 12, color: Colors.white),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    // Legends
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: [
                        if (remaining > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                color: Colors.green,
                              ),
                              const SizedBox(width: 8),
                              Text('Remaining: \$${remaining.toStringAsFixed(2)}'),
                            ],
                          ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 16,
                              height: 16,
                              color: remaining >= 0 ? Colors.redAccent : Colors.orange,
                            ),
                            const SizedBox(width: 8),
                            Text(remaining >= 0 ? 'Spent: \$${moneySpent.toStringAsFixed(2)}' : 'Overspent: \$${moneySpent.toStringAsFixed(2)}'),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text('Transaction Categories', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    FutureBuilder<Map<String, double>>(
                      future: _getCategoryTotals(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const CircularProgressIndicator();
                        } else if (snapshot.hasError) {
                          return const Text('Error loading categories');
                        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                          return const Text('No transactions');
                        } else {
                          final categoryTotals = snapshot.data!;
                          final categories = categoryTotals.keys.toList();
                          final values = categoryTotals.values.toList();
                          return SizedBox(
                            height: 250,
                            child: BarChart(
                              BarChartData(
                                barGroups: List.generate(categories.length, (index) {
                                  return BarChartGroupData(
                                    x: index,
                                    barRods: [
                                      BarChartRodData(
                                        toY: values[index],
                                        color: Colors.green,
                                        width: 20,
                                      ),
                                    ],
                                  );
                                }),
                                titlesData: FlTitlesData(
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (value, meta) {
                                        if (value.toInt() < categories.length) {
                                          return RotatedBox(
                                            quarterTurns: 1, // Rotate 90 degrees for vertical labels
                                            child: Text(
                                              categories[value.toInt()],
                                              style: const TextStyle(fontSize: 10),
                                              textAlign: TextAlign.center,
                                            ),
                                          );
                                        }
                                        return const Text('');
                                      },
                                      reservedSize: 60, // Increase reserved size for rotated labels
                                    ),
                                  ),
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (value, meta) {
                                        return Text(
                                          '\$${value.toStringAsFixed(0)}',
                                          style: const TextStyle(fontSize: 10),
                                        );
                                      },
                                    ),
                                  ),
                                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                ),
                                borderData: FlBorderData(show: true),
                                gridData: FlGridData(show: true),
                              ),
                            ),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Total: \$${total.toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
