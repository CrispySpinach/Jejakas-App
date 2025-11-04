import 'package:flutter/material.dart';
import 'package:jejakas_app/platform_channel/native_services.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  final NativeService _firestoreService = NativeService();
  final currencyFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  DateTime _selectedDate = DateTime.now();
  bool _isLoading = true;
  int _selectedMode = 0;

  List<PieChartSectionData> _incomeChartData = [];
  List<Widget> _incomeLegend = [];
  List<PieChartSectionData> _expenseChartData = [];
  List<Widget> _expenseLegend = [];
  double _totalIncome = 0;
  double _totalExpense = 0;

  List<Map<String, String>> _categories = [];

  final List<Color> _chartColors = [
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.red,
    Colors.purple,
    Colors.teal,
    Colors.pink,
    Colors.amber,
    Colors.cyan,
    Colors.indigo,
  ];

  @override
  void initState() {
    super.initState();
    Intl.defaultLocale = 'id_ID';
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);

    final results = await Future.wait([
      _firestoreService.getUserData(),
      _firestoreService.getTransactions(
        _selectedDate.year,
        _selectedDate.month,
      ),
    ]);

    final wrappedUserData = results[0] as Map<String, dynamic>?;
    final transactions = results[1] as List<Map<String, dynamic>>;

    if (wrappedUserData != null && wrappedUserData['userData'] != null) {
      final userData = Map<String, dynamic>.from(wrappedUserData['userData']);
      if (userData['user_categories'] != null) {
        _categories = (userData['user_categories'] as List)
            .map((category) => Map<String, String>.from(category))
            .toList();
      }
    }

    Map<String, double> incomeCategoryMap = {};
    Map<String, double> expenseCategoryMap = {};
    double tempIncome = 0;
    double tempExpense = 0;

    for (var trx in transactions) {
      String category = trx['category'] ?? 'Lainnya';
      double total = (trx['total'] as num?)?.toDouble() ?? 0.0;

      if (trx['type'] == 'income') {
        incomeCategoryMap[category] =
            (incomeCategoryMap[category] ?? 0) + total;
        tempIncome += total;
      } else {
        expenseCategoryMap[category] =
            (expenseCategoryMap[category] ?? 0) + total;
        tempExpense += total;
      }
    }

    final (incomeChart, incomeLegend) = _createChartData(
      incomeCategoryMap,
      tempIncome,
    );
    final (expenseChart, expenseLegend) = _createChartData(
      expenseCategoryMap,
      tempExpense,
    );

    if (mounted) {
      setState(() {
        _totalIncome = tempIncome;
        _totalExpense = tempExpense;
        _incomeChartData = incomeChart;
        _incomeLegend = incomeLegend;
        _expenseChartData = expenseChart;
        _expenseLegend = expenseLegend;
        _isLoading = false;
      });
    }
  }

  (List<PieChartSectionData>, List<Widget>) _createChartData(
    Map<String, double> data,
    double totalSum,
  ) {
    if (totalSum == 0) {
      return ([], [const Center(child: Text("Tidak ada data."))]);
    }

    final List<PieChartSectionData> chartData = [];
    final List<Widget> legendData = [];
    int colorIndex = 0;

    final sortedEntries = data.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    for (var entry in sortedEntries) {
      final percentage = (entry.value / totalSum) * 100;
      final color = _chartColors[colorIndex % _chartColors.length];

      chartData.add(
        PieChartSectionData(
          color: color,
          value: entry.value,
          title: '${percentage.toStringAsFixed(1)}%',
          radius: 100,
          titleStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            shadows: [Shadow(color: Colors.black, blurRadius: 2)],
          ),
        ),
      );

      // Data untuk Legenda
      legendData.add(
        _buildLegendItem(
          color: color,
          text: entry.key,
          percentage: percentage,
          amount: entry.value,
        ),
      );
      colorIndex++;
    }
    return (chartData, legendData);
  }

  void _changeMonth(int monthOffset) {
    setState(() {
      _selectedDate = DateTime(
        _selectedDate.year,
        _selectedDate.month + monthOffset,
        1,
      );
    });
    _fetchData(); // Ambil data untuk bulan yang baru
  }

  @override
  Widget build(BuildContext context) {
    bool isExpenseMode = _selectedMode == 1;

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6FC3F7), Color(0xFFC2FDFF)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildMonthSelector(),
                _buildModeSelector(),

                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : SingleChildScrollView(
                          child: Column(
                            children: [
                              const SizedBox(height: 30),
                              _buildPieChart(
                                isExpenseMode
                                    ? _expenseChartData
                                    : _incomeChartData,
                              ),
                              const SizedBox(height: 40),
                              ...isExpenseMode ? _expenseLegend : _incomeLegend,
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios, size: 20),
            onPressed: () => _changeMonth(-1),
          ),
          Text(
            DateFormat('MMM yyyy').format(_selectedDate),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios, size: 20),
            onPressed: () => _changeMonth(1),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: ToggleButtons(
        isSelected: [_selectedMode == 0, _selectedMode == 1],
        onPressed: (index) => setState(() => _selectedMode = index),
        borderRadius: BorderRadius.circular(20),
        selectedColor: Colors.white,
        fillColor: Colors.blueAccent.withValues(alpha: 0.8),
        color: Colors.black54,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                const Text('Pemasukan'),
                Text(
                  currencyFormatter.format(_totalIncome),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                const Text('Pengeluaran'),
                Text(
                  currencyFormatter.format(_totalExpense),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPieChart(List<PieChartSectionData> data) {
    return SizedBox(
      height: 250,
      child: data.isEmpty
          ? const Center(child: Text('Tidak ada data'))
          : PieChart(
              PieChartData(
                sections: data,
                centerSpaceRadius: 40,
                sectionsSpace: 2,
              ),
            ),
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required String text,
    required double percentage,
    required double amount,
  }) {
    final categoryData = _categories.firstWhere(
      (cat) => cat['name'] == text,
      orElse: () => {'icon': '📎', 'name': 'Lainnya'},
    );
    final String icon = categoryData['icon'] ?? '📎';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${percentage.toStringAsFixed(0)}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(icon, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Text(
                text,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          Text(
            currencyFormatter.format(amount),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }
}
