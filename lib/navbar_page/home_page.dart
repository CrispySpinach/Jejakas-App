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
  final List<Map<String, String>> _defaultCategories = [
    {'icon': '🍜', 'name': 'Makanan'},
    {'icon': '🤑', 'name': 'Uang Jajan'},
    {'icon': '🧑‍🤝‍🧑', 'name': 'Kehidupan sosial'},
    {'icon': '🚕', 'name': 'Transportasi'},
    {'icon': '🖼️', 'name': 'Kultur'},
    {'icon': '🏠', 'name': 'Kebutuhan harian'},
    {'icon': '👕', 'name': 'Pakaian'},
    {'icon': '💄', 'name': 'Kecantikan'},
    {'icon': '🧘', 'name': 'Kesehatan'},
    {'icon': '🎓', 'name': 'Pendidikan'},
    {'icon': '🎁', 'name': 'Hadiah'},
    {'icon': '📎', 'name': 'Lainnya'},
  ];
  final List<String> _defaultAssets = ['Tunai', 'Debit', 'Credit'];
  List<Map<String, String>> _categories = [];
  List<String> _assets = [];

  String formatCompactCurrency(double amount) {
    if (amount >= 1000000000000) {
      double value = amount / 1000000000000;
      return 'Rp ${NumberFormat('0.#', 'id_ID').format(value)} T';
    } else if (amount >= 1000000000) {
      double value = amount / 1000000000;
      return 'Rp ${NumberFormat('0.#', 'id_ID').format(value)} M';
    } else if (amount >= 10000000) {
      double value = amount / 1000000;
      return 'Rp ${NumberFormat('0.#', 'id_ID').format(value)} Jt';
    } else {
      return currencyFormatter.format(amount);
    }
  }

  @override
  void initState() {
    super.initState();
    Intl.defaultLocale = 'id_ID';
    _categories = List.from(_defaultCategories);
    _assets = List.from(_defaultAssets);
    _fetchData();
  }

  void _showTransactionDetails(Map<String, dynamic> trx) {
    final formKey = GlobalKey<FormState>();
    final Map<String, dynamic> updatedTransaction = Map.from(trx);

    DateTime selectedDateForEdit =
        DateTime.fromMillisecondsSinceEpoch(trx['createdAt']);
    final totalController = TextEditingController(
      text: currencyFormatter.format((trx['total'] as num?)?.toDouble() ?? 0.0)
    );
    final noteController = TextEditingController(text: trx['notes'] ?? '');
    String selectedCategoryForEdit = trx['category'] ?? 'Lainnya';
    String selectedAssetForEdit = trx['asset'] ?? 'Tanpa Aset';
    if (!_assets.contains(selectedAssetForEdit)) {
      selectedAssetForEdit = _assets.isNotEmpty ? _assets.first : 'Tanpa Aset';
    }
    if (!_categories.any((cat) => cat['name'] == selectedCategoryForEdit)) {
      selectedCategoryForEdit = _categories.isNotEmpty ? _categories.first['name']! : 'Lainnya';
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            
            Future<void> pickDate() async {
              final DateTime? picked = await showDatePicker(
                context: context,
                initialDate: selectedDateForEdit,
                firstDate: DateTime(2000),
                lastDate: DateTime(2101),
              );
              if (picked != null && picked != selectedDateForEdit) {
                dialogSetState(() {
                  selectedDateForEdit = picked;
                });
              }
            }

            return AlertDialog(
              title: const Text("Edit Transaksi"),
              contentPadding: const EdgeInsets.fromLTRB(24.0, 20.0, 24.0, 0.0),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.calendar_today, color: Colors.blue),
                        title: const Text('Tanggal'),
                        subtitle: Text(
                          DateFormat('EEEE, dd/MM/yyyy', 'id_ID').format(selectedDateForEdit),
                        ),
                        onTap: pickDate,
                      ),
                      TextFormField(
                        controller: totalController,
                        decoration: const InputDecoration(
                          labelText: 'Total',
                          icon: Icon(Icons.account_balance_wallet),
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Total tidak boleh kosong';
                          }
                          if (value.replaceAll(RegExp(r'[^0-t0-9]'), '').isEmpty) {
                            return 'Format angka salah';
                          }
                          return null;
                        },
                        onChanged: (value) {
                          String cleanValue = value.replaceAll(
                            RegExp(r'[^0-9]'),
                            '',
                          );
                          if (cleanValue.isNotEmpty) {
                            double parsedValue = double.parse(
                              cleanValue,
                            );
                            String formattedValue = currencyFormatter.format(parsedValue);
                            if (value != formattedValue) {
                              totalController.value = TextEditingValue(
                                text: formattedValue,
                                selection: TextSelection.fromPosition(
                                  TextPosition(
                                    offset: formattedValue.length,
                                  ),
                                ),
                              );
                            }
                          }
                        },
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: selectedAssetForEdit,
                        decoration: const InputDecoration(
                          labelText: 'Aset',
                          icon: Icon(Icons.credit_card),
                        ),
                        items: _assets.map((String asset) { 
                          return DropdownMenuItem<String>(
                            value: asset,
                            child: Text(asset),
                          );
                        }).toList(),
                        onChanged: (newValue) {
                          dialogSetState(() {
                            selectedAssetForEdit = newValue!;
                          });
                        },
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: selectedCategoryForEdit,
                        decoration: const InputDecoration(
                          labelText: 'Kategori',
                          icon: Icon(Icons.category),
                        ),
                        items: _categories.map((Map<String, String> category) {
                          return DropdownMenuItem<String>(
                            value: category['name'],
                            child: Text(category['name']!),
                          );
                        }).toList(),
                        onChanged: (newValue) {
                          dialogSetState(() {
                            selectedCategoryForEdit = newValue!;
                          });
                        },
                      ),
                      TextFormField(
                        controller: noteController,
                        decoration: const InputDecoration(
                          labelText: 'Catatan (Opsional)',
                          icon: Icon(Icons.note),
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  child: const Text('Batal'),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                TextButton(
                  child: const Text('Simpan'),
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      final totalString = totalController.text.replaceAll(
                        RegExp(r'[^0-9]'),
                        '',
                      );
                      updatedTransaction['total'] = double.tryParse(totalString) ?? 0.0;
                      updatedTransaction['createdAt'] = selectedDateForEdit.millisecondsSinceEpoch;
                      updatedTransaction['category'] = selectedCategoryForEdit;
                      updatedTransaction['asset'] = selectedAssetForEdit;
                      updatedTransaction['notes'] = noteController.text;
                      final navigator = Navigator.of(context);
                      await _nativeService.updateTransaction(updatedTransaction);
                      if (mounted) {
                        navigator.pop();
                        _fetchTransactionsOnly();
                      }
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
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
        final userCategories = (userData['user_categories'] as List)
            .map((category) => Map<String, String>.from(category))
            .toList();
        if (userCategories.isNotEmpty) {
          _categories = userCategories;
        }
      }
      if (userData['user_assets'] != null) {
        final userAssets = List<String>.from(userData['user_assets']);
        if (userAssets.isNotEmpty) {
          _assets = userAssets;
        }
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
          formatCompactCurrency(amount),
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
                            formatCompactCurrency(dailyIncome),
                            style: TextStyle(color: Colors.blue.shade700),
                          ),
                        const SizedBox(width: 8),
                        if (dailyExpense > 0)
                          Text(
                            formatCompactCurrency(dailyExpense),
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
      onTap: () {
        _showTransactionDetails(trx);
      },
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
        formatCompactCurrency(total),
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: color,
          fontSize: 16,
        ),
      ),
    );
  }
}
