import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/transaction_provider.dart';
import '../providers/settings_provider.dart';
import '../models/transaction.dart';

enum ChartType { pie, bar, budget, graph }
enum FilterType { all, income, expense }

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  ChartType _selectedChart = ChartType.pie;
  FilterType _filter = FilterType.all;
  bool _showNet = false; // для графика: учитывать расходы

  @override
  Widget build(BuildContext context) {
    final accentColor = Provider.of<SettingsProvider>(context).accentColor;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: const Text('Статистика'),
        centerTitle: false,
        actions: [
          // Фильтр по типу
          PopupMenuButton<FilterType>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) => setState(() => _filter = value),
            itemBuilder: (context) => [
              const PopupMenuItem(value: FilterType.all, child: Text('Все')),
              const PopupMenuItem(value: FilterType.income, child: Text('Доходы')),
              const PopupMenuItem(value: FilterType.expense, child: Text('Расходы')),
            ],
          ),
        ],
      ),
      body: Consumer<TransactionProvider>(
        builder: (context, provider, child) {
          // Фильтруем транзакции
          final filtered = provider.transactions.where((t) {
            if (_filter == FilterType.income) return t.type == 'income';
            if (_filter == FilterType.expense) return t.type == 'expense';
            return true;
          }).toList();

          // Данные для диаграмм
          final expenses = _groupByCategory(filtered.where((t) => t.type == 'expense').toList());
          final incomes = _groupByCategory(filtered.where((t) => t.type == 'income').toList());
          final totalExpense = expenses.values.fold(0.0, (sum, v) => sum + v);
          final totalIncome = incomes.values.fold(0.0, (sum, v) => sum + v);

          // Данные для графика (по дням)
          final dailyData = _groupByDay(filtered);
          final List<DateTime> days = dailyData.keys.toList()..sort();
          final List<double> incomeValues = days.map((d) => dailyData[d]!['income'] ?? 0).toList();
          final List<double> expenseValues = days.map((d) => dailyData[d]!['expense'] ?? 0).toList();
          final List<double> netValues = List.generate(days.length, (i) => incomeValues[i] - expenseValues[i]);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Переключатель типов диаграмм
                Row(
                  children: [
                    _buildChartTypeButton(ChartType.pie, 'Круг', accentColor),
                    const SizedBox(width: 8),
                    _buildChartTypeButton(ChartType.bar, 'Столбцы', accentColor),
                    const SizedBox(width: 8),
                    _buildChartTypeButton(ChartType.budget, 'Бюджет', accentColor),
                    const SizedBox(width: 8),
                    _buildChartTypeButton(ChartType.graph, 'График', accentColor),
                  ],
                ),
                const SizedBox(height: 16),

                // Отображение диаграммы с легендой
                if (_selectedChart != ChartType.graph && (expenses.isEmpty || totalExpense == 0))
                  const Center(child: Text('Нет данных для отображения'))
                else if (_selectedChart == ChartType.budget && (incomes.isEmpty && expenses.isEmpty))
                  const Center(child: Text('Нет данных для отображения'))
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 250,
                            child: _buildChart(
                              expenses,
                              incomes,
                              totalExpense,
                              totalIncome,
                              accentColor,
                              dailyData,
                              days,
                              incomeValues,
                              expenseValues,
                              netValues,
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Легенда
                          _buildLegend(),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 24),

                // Список транзакций
                const Text(
                  'Операции',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                if (filtered.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Text('Нет операций'),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final t = filtered[index];
                      return Dismissible(
                        key: Key(t.id?.toString() ?? UniqueKey().toString()),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) {
                          provider.deleteTransaction(t.id!);
                        },
                        child: Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: t.type == 'income' ? Colors.green[100] : Colors.red[100],
                                  child: Icon(
                                    t.type == 'income' ? Icons.arrow_upward : Icons.arrow_downward,
                                    color: t.type == 'income' ? Colors.green : Colors.red,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(t.title, style: const TextStyle(fontWeight: FontWeight.w500)),
                                      Text('${t.category} • ${t.formattedDate}',
                                          style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 12)),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${t.type == 'income' ? '+' : '-'}${t.amount.toStringAsFixed(2)} ₽',
                                  style: TextStyle(
                                    color: t.type == 'income' ? Colors.green : Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- Вспомогательные методы ---

  Map<String, double> _groupByCategory(List<Transaction> transactions) {
    Map<String, double> map = {};
    for (var t in transactions) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    return map;
  }

  Map<DateTime, Map<String, double>> _groupByDay(List<Transaction> transactions) {
    Map<DateTime, Map<String, double>> map = {};
    for (var t in transactions) {
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      if (!map.containsKey(day)) {
        map[day] = {'income': 0.0, 'expense': 0.0};
      }
      if (t.type == 'income') {
        map[day]!['income'] = (map[day]!['income'] ?? 0) + t.amount;
      } else {
        map[day]!['expense'] = (map[day]!['expense'] ?? 0) + t.amount;
      }
    }
    return map;
  }

  Widget _buildChartTypeButton(ChartType type, String label, Color accentColor) {
    final isSelected = _selectedChart == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedChart = type),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? accentColor : Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Theme.of(context).textTheme.bodyMedium?.color,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChart(
    Map<String, double> expenses,
    Map<String, double> incomes,
    double totalExpense,
    double totalIncome,
    Color accentColor,
    Map<DateTime, Map<String, double>> dailyData,
    List<DateTime> days,
    List<double> incomeValues,
    List<double> expenseValues,
    List<double> netValues,
  ) {
    switch (_selectedChart) {
      case ChartType.pie:
        return _buildPieChart(expenses, totalExpense);
      case ChartType.bar:
        return _buildBarChart(expenses, totalExpense, accentColor);
      case ChartType.budget:
        return _buildBudgetChart(incomes, expenses, totalIncome, totalExpense, accentColor);
      case ChartType.graph:
        return _buildLineChart(days, incomeValues, expenseValues, netValues, accentColor);
    }
  }

  // --- Круговая диаграмма ---
  Widget _buildPieChart(Map<String, double> expenses, double total) {
    final colors = [
      Colors.blue,
      Colors.red,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.pink,
    ];
    List<PieChartSectionData> sections = [];
    int index = 0;
    expenses.forEach((category, amount) {
      final percent = (amount / total * 100);
      sections.add(
        PieChartSectionData(
          color: colors[index % colors.length],
          value: amount,
          title: percent > 3 ? '${percent.toStringAsFixed(0)}%' : '',
          radius: 60,
          titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      );
      index++;
    });
    return PieChart(
      PieChartData(
        sections: sections,
        centerSpaceRadius: 30,
        sectionsSpace: 2,
      ),
    );
  }

  // --- Столбчатая диаграмма ---
  Widget _buildBarChart(Map<String, double> expenses, double total, Color accentColor) {
    final categories = expenses.keys.toList();
    final values = expenses.values.toList();
    if (categories.isEmpty) return const Center(child: Text('Нет данных'));
    return BarChart(
      BarChartData(
        barGroups: List.generate(categories.length, (i) {
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: values[i],
                color: accentColor,
                width: 16,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          );
        }),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < categories.length) {
                  return Text(categories[index], style: const TextStyle(fontSize: 10));
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        gridData: FlGridData(show: false),
        borderData: FlBorderData(show: false),
      ),
    );
  }

  // --- Бюджет (широкая полоса) ---
  Widget _buildBudgetChart(
    Map<String, double> incomes,
    Map<String, double> expenses,
    double totalIncome,
    double totalExpense,
    Color accentColor,
  ) {
    final total = totalIncome + totalExpense;
    if (total == 0) return const Center(child: Text('Нет данных'));

    // Цвета для расходов (кроме акцентного)
    final expenseColors = [
      Colors.red,
      Colors.orange,
      Colors.blue,
      Colors.purple,
      Colors.teal,
      Colors.pink,
      Colors.brown,
    ];

    // Формируем сегменты: сначала доходы, потом расходы
    List<Map<String, dynamic>> segments = [];

    // Доходы
    if (totalIncome > 0) {
      segments.add({
        'label': 'Доходы (${incomes.keys.join(", ")})',
        'value': totalIncome,
        'color': accentColor,
        'type': 'income',
      });
    }

    // Расходы по категориям
    int idx = 0;
    expenses.forEach((category, amount) {
      segments.add({
        'label': category,
        'value': amount,
        'color': expenseColors[idx % expenseColors.length],
        'type': 'expense',
      });
      idx++;
    });

    // Рисуем горизонтальную полосу
    return Column(
      children: [
        SizedBox(
          height: 40,
          child: Row(
            children: segments.map((s) {
              final width = (s['value'] / total) * 100;
              return Expanded(
                flex: width.toInt(),
                child: Container(
                  height: 40,
                  color: s['color'],
                  child: Center(
                    child: Text(
                      '${(s['value'] / total * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        // Легенда для бюджета показывается отдельно, но мы используем общую _buildLegend
      ],
    );
  }

  // --- Линейный график ---
  Widget _buildLineChart(
    List<DateTime> days,
    List<double> incomeValues,
    List<double> expenseValues,
    List<double> netValues,
    Color accentColor,
  ) {
    if (days.isEmpty) return const Center(child: Text('Нет данных'));

    // Чекбокс "с учетом расходов"
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Text('С учётом расходов'),
            Checkbox(
              value: _showNet,
              onChanged: (val) => setState(() => _showNet = val!),
            ),
          ],
        ),
        SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              lineBarsData: [
                LineChartBarData(
                  spots: List.generate(days.length, (i) {
                    final value = _showNet ? netValues[i] : incomeValues[i];
                    return FlSpot(i.toDouble(), value);
                  }),
                  color: accentColor,
                  barWidth: 3,
                  isCurved: true,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(show: false),
                ),
                if (_showNet)
                  LineChartBarData(
                    spots: List.generate(days.length, (i) {
                      return FlSpot(i.toDouble(), expenseValues[i]);
                    }),
                    color: Colors.red,
                    barWidth: 3,
                    isCurved: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(show: false),
                  ),
              ],
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index >= 0 && index < days.length) {
                        return Text(
                          '${days[index].day}.${days[index].month}',
                          style: const TextStyle(fontSize: 10),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                topTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
              ),
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      return LineTooltipItem(
                        '${spot.y.toStringAsFixed(0)} ₽',
                        const TextStyle(color: Colors.white),
                      );
                    }).toList();
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --- Легенда (общая для всех диаграмм) ---
  Widget _buildLegend() {
    // Для круговой и столбчатой - категории расходов
    // Для бюджета - доходы и расходы
    // Для графика - линии
    // Определим на основе текущего типа и данных
    return Consumer<TransactionProvider>(
      builder: (context, provider, child) {
        final filtered = provider.transactions.where((t) {
          if (_filter == FilterType.income) return t.type == 'income';
          if (_filter == FilterType.expense) return t.type == 'expense';
          return true;
        }).toList();

        final expenses = _groupByCategory(filtered.where((t) => t.type == 'expense').toList());
        final incomes = _groupByCategory(filtered.where((t) => t.type == 'income').toList());

        if (_selectedChart == ChartType.pie || _selectedChart == ChartType.bar) {
          // Легенда расходов
          final colors = [
            Colors.blue,
            Colors.red,
            Colors.green,
            Colors.orange,
            Colors.purple,
            Colors.teal,
            Colors.pink,
          ];
          int idx = 0;
          return Wrap(
            spacing: 8,
            children: expenses.keys.map((cat) {
              final color = colors[idx++ % colors.length];
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 12, height: 12, color: color),
                  const SizedBox(width: 4),
                  Text('$cat (${expenses[cat]!.toStringAsFixed(0)} ₽)'),
                ],
              );
            }).toList(),
          );
        } else if (_selectedChart == ChartType.budget) {
          // Легенда: доходы акцентным, расходы разными
          final accentColor = Provider.of<SettingsProvider>(context).accentColor;
          final expenseColors = [
            Colors.red,
            Colors.orange,
            Colors.blue,
            Colors.purple,
            Colors.teal,
            Colors.pink,
          ];
          int idx = 0;
          List<Widget> items = [];
          if (incomes.isNotEmpty) {
            items.add(Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 12, height: 12, color: accentColor),
                const SizedBox(width: 4),
                Text('Доходы (${incomes.values.fold(0.0, (s,v)=>s+v).toStringAsFixed(0)} ₽)'),
              ],
            ));
          }
          expenses.forEach((cat, amount) {
            final color = expenseColors[idx++ % expenseColors.length];
            items.add(Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 12, height: 12, color: color),
                const SizedBox(width: 4),
                Text('$cat ($amount ₽)'),
              ],
            ));
          });
          return Wrap(
            spacing: 8,
            children: items,
          );
        } else if (_selectedChart == ChartType.graph) {
          // Легенда для графика
          final accentColor = Provider.of<SettingsProvider>(context).accentColor;
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 12, height: 3, color: accentColor),
                  const SizedBox(width: 4),
                  Text(_showNet ? 'Баланс' : 'Доходы'),
                ],
              ),
              if (_showNet) ...[
                const SizedBox(width: 16),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 12, height: 3, color: Colors.red),
                    const SizedBox(width: 4),
                    const Text('Расходы'),
                  ],
                ),
              ],
            ],
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}