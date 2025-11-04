import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:jejakas_app/platform_channel/native_services.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final NativeService _nativeService = NativeService();
  final currencyFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = true;
  List<Map<String, dynamic>> transactions = [];
  Map<String, List<Map<String, dynamic>>> _groupedTransactions = {};
  double _totalIncome = 0.0;
  double _totalExpense = 0.0;
  List<Map<String, String>> _categories = [];

  @override
  void initState() {
    super.initState();
    Intl.defaultLocale = 'id_ID';
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);

    final results = await Future.wait([
      _nativeService.getUserData(),
      _nativeService.getTransactions(_selectedDate.year, _selectedDate.month),
    ]);
    final wrappedUserData = results[0] as Map<String, dynamic>?;
    final transactionData = results[1] as List<Map<String, dynamic>>;

    if (wrappedUserData != null && wrappedUserData['userData'] != null) {
      final userData = Map<String, dynamic>.from(wrappedUserData['userData']);
      if (userData['user_categories'] != null) {
        _categories = (userData['user_categories'] as List)
            .map((category) => Map<String, String>.from(category))
            .toList();
      }
    }

    double tempIncome = 0.0;
    double tempExpense = 0.0;
    Map<String, List<Map<String, dynamic>>> tempGrouped = {};

    for (var trx in transactionData) {
      String type = trx['type'] ?? 'expense';
      double total = (trx['total'] as num?)?.toDouble() ?? 0.0;

      if (type == 'income') {
        tempIncome += total;
      } else {
        tempExpense += total;
      }

      DateTime date = DateTime.fromMillisecondsSinceEpoch(trx['createdAt']);
      String dayKey = DateFormat('dd EEE, dd/MM/yyyy').format(date);

      if (tempGrouped[dayKey] == null) {
        tempGrouped[dayKey] = [];
      }
      tempGrouped[dayKey]!.add(trx);
    }

    if (mounted) {
      setState(() {
        transactions = transactionData;
        _totalIncome = tempIncome;
        _totalExpense = tempExpense;
        _groupedTransactions = tempGrouped;
        _isLoading = false;
      });
    }
  }

  void _changeMonth(int monthOffset) {
    setState(() {
      _selectedDate = DateTime(
        _selectedDate.year,
        _selectedDate.month + monthOffset,
        1,
      );
    });
    _fetchTransactionsOnly();
  }

  Future<void> _fetchTransactionsOnly() async {
    setState(() => _isLoading = true);
    final data = await _nativeService.getTransactions(
      _selectedDate.year,
      _selectedDate.month,
    );
    double tempIncome = 0.0;
    double tempExpense = 0.0;
    Map<String, List<Map<String, dynamic>>> tempGrouped = {};
    for (var trx in data) {
      String type = trx['type'] ?? 'expense';
      double total = (trx['total'] as num?)?.toDouble() ?? 0.0;
      if (type == 'income') {
        tempIncome += total;
      } else {
        tempExpense += total;
      }
      DateTime date = DateTime.fromMillisecondsSinceEpoch(trx['createdAt']);
      String dayKey = DateFormat('dd EEE, dd/MM/yyyy').format(date);
      if (tempGrouped[dayKey] == null) tempGrouped[dayKey] = [];
      tempGrouped[dayKey]!.add(trx);
    }
    if (mounted) {
      setState(() {
        transactions = data;
        _totalIncome = tempIncome;
        _totalExpense = tempExpense;
        _groupedTransactions = tempGrouped;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
                _buildSummaryHeader(),
                const Divider(
                  color: Colors.black26,
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                ),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _buildTransactionList(),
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

  Widget _buildSummaryHeader() {
    final double total = _totalIncome - _totalExpense;
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildSummaryItem('Pemasukan', _totalIncome, Colors.blue.shade700),
          _buildSummaryItem('Pengeluaran', _totalExpense, Colors.red.shade700),
          _buildSummaryItem('Total', total, Colors.black),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, double amount, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: Colors.black54),
        ),
        Text(
          currencyFormatter.format(amount),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionList() {
    if (_groupedTransactions.isEmpty) {
      return const Center(child: Text('Tidak ada transaksi di bulan ini.'));
    }

    final sortedKeys = _groupedTransactions.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return ListView.builder(
      itemCount: sortedKeys.length,
      itemBuilder: (context, index) {
        final dayKey = sortedKeys[index];
        final transactionsForDay = _groupedTransactions[dayKey]!;

        double dailyIncome = 0;
        double dailyExpense = 0;
        for (var trx in transactionsForDay) {
          if (trx['type'] == 'income') {
            dailyIncome += trx['total'];
          } else {
            dailyExpense += trx['total'];
          }
        }

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          color: Colors.white.withValues(alpha: 0.8),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      dayKey,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Row(
                      children: [
                        if (dailyIncome > 0)
                          Text(
                            currencyFormatter.format(dailyIncome),
                            style: TextStyle(color: Colors.blue.shade700),
                          ),
                        const SizedBox(width: 8),
                        if (dailyExpense > 0)
                          Text(
                            currencyFormatter.format(dailyExpense),
                            style: TextStyle(color: Colors.red.shade700),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Colors.black12),
              ...transactionsForDay.map((trx) => _buildTransactionItem(trx)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTransactionItem(Map<String, dynamic> trx) {
    final bool isIncome = trx['type'] == 'income';
    final double total = (trx['total'] as num?)?.toDouble() ?? 0.0;
    final Color color = isIncome ? Colors.blue.shade700 : Colors.red.shade700;
    final String categoryName = trx['category'] ?? 'Lainnya';
    final categoryData = _categories.firstWhere(
      (cat) => cat['name'] == categoryName,
      orElse: () => {'icon': '📎', 'name': 'Lainnya'},
    );
    final String icon = categoryData['icon'] ?? '📎';

    return ListTile(
      leading: Text(icon, style: const TextStyle(fontSize: 30)),
      title: Text(
        categoryName,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        trx['asset'] ?? 'Tanpa Aset',
        style: const TextStyle(color: Colors.black54),
      ),
      trailing: Text(
        currencyFormatter.format(total),
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: color,
          fontSize: 16,
        ),
      ),
    );
  }
}
