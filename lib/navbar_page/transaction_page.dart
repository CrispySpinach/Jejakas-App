import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:jejakas_app/pages/scanner_page.dart';
import 'package:jejakas_app/platform_channel/native_services.dart';
import 'package:jejakas_app/pages/manage_categories_page.dart';
import 'package:jejakas_app/pages/manage_assets_page.dart';

class TransactionPage extends StatefulWidget {
  const TransactionPage({super.key});

  @override
  State<TransactionPage> createState() => _TransactionPageState();
}

class _TransactionPageState extends State<TransactionPage> {
  final _formKey = GlobalKey<FormState>();
  final _nativeService = NativeService();
  final _dateController = TextEditingController();
  final _totalController = TextEditingController();
  final _categoryController = TextEditingController();
  final _assetController = TextEditingController();
  final _notesController = TextEditingController();
  final currencyFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  int _selectedMode = 0;
  bool _isLoading = true;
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

  late List<Map<String, String>> _categories = [];
  late List<String> _assets = [];

  @override
  void initState() {
    super.initState();
    _categories = List.from(_defaultCategories);
    _assets = List.from(_defaultAssets);
    _fetchPersistedData();
  }

  @override
  void dispose() {
    _dateController.dispose();
    _totalController.dispose();
    _categoryController.dispose();
    _assetController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _fetchPersistedData() async {
    final wrappedData = await _nativeService.getUserData();
    if (mounted) {
      setState(() {
        if (wrappedData != null && wrappedData['userData'] != null) {
          final userData = Map<String, dynamic>.from(wrappedData['userData']);

          if (userData['user_categories'] != null) {
            _categories = (userData['user_categories'] as List)
                .map((category) => Map<String, String>.from(category))
                .toList();
          }

          if (userData['user_assets'] != null) {
            _assets = List<String>.from(userData['user_assets']);
          }
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _presentDatePicker() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (pickedDate != null) {
      // Format tanggal sesuai dd/MM/yyyy
      final formattedDate = DateFormat('dd/MM/yyyy').format(pickedDate);
      setState(() {
        _dateController.text = formattedDate;
      });
    }
  }

  Future<void> _scanNota() async {
    final imageFile = await Navigator.of(
      context,
    ).push<XFile>(MaterialPageRoute(builder: (context) => const ScannerPage()));
    if (imageFile != null) {
      setState(() => _isLoading = true);
      final extractedData = await _nativeService.scanReceipt(imageFile.path);
      if (extractedData != null) {
        setState(() {
          final total = extractedData['total'] as double?;
          final date = extractedData['date'] as String?;
          if (total != null) {
            _totalController.text = currencyFormatter.format(total);
          }
          if (date != null) {
            _dateController.text = date;
          }
        });
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sesi Anda telah berakhir. Silakan login kembali.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    try {
      final totalString = _totalController.text.replaceAll(
        RegExp(r'[^0-9]'),
        '',
      );
      final totalDouble = double.tryParse(totalString) ?? 0.0;
      final transactionData = {
        'uid': user.uid,
        'type': _selectedMode == 0 ? 'income' : 'expense',
        'date': _dateController.text.trim(),
        'total': totalDouble,
        'category': _categoryController.text.trim(),
        'asset': _assetController.text.trim(),
        'notes': _notesController.text.trim(),
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      };
      await _nativeService.saveTransaction(transactionData);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Transaksi berhasil disimpan'),
            backgroundColor: Colors.green,
          ),
        );
        _formKey.currentState?.reset();
        _dateController.clear();
        _totalController.clear();
        _categoryController.clear();
        _assetController.clear();
        _notesController.clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showCategoryPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(16.0),
          height: 450,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 48),
                  const Text(
                    'Kategori',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.blueAccent,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blueAccent),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          final updatedList =
                              await Navigator.push<List<Map<String, String>>>(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ManageCategoriesPage(
                                    initialCategories: _categories,
                                  ),
                                ),
                              );
                          if (updatedList != null && mounted) {
                            setState(() {
                              _categories = updatedList;
                            });
                            try {
                              await _nativeService.updateUserData({
                                'user_categories': updatedList,
                              });
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Gagal menyimpan kategori: $e',
                                    ),
                                  ),
                                );
                              }
                            }
                          }
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.blueAccent),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(color: Colors.black),
              Expanded(
                child: GridView.builder(
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 1.2,
                  ),
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final category = _categories[index];
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _categoryController.text = category['name']!;
                        });
                        Navigator.pop(context);
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            category['icon']!,
                            style: const TextStyle(fontSize: 32),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            category['name']!,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAssetPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pilih Aset',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blueAccent),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          final updatedList =
                              await Navigator.push<List<String>>(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      ManageAssetsPage(initialAssets: _assets),
                                ),
                              );
                          if (updatedList != null && mounted) {
                            setState(() {
                              _assets = updatedList;
                            });
                            try {
                              await _nativeService.updateUserData({
                                'user_assets': updatedList,
                              });
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Gagal menyimpan aset: $e'),
                                  ),
                                );
                              }
                            }
                          }
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.blueAccent),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(color: Colors.grey),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20.0),
                child: Wrap(
                  spacing: 12.0,
                  runSpacing: 12.0,
                  alignment: WrapAlignment.center,
                  children: _assets.map((assetName) {
                    return ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _assetController.text = assetName;
                        });
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade50,
                        foregroundColor: Colors.blue.shade800,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        assetName,
                        style: const TextStyle(fontSize: 16),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isExpenseMode = _selectedMode == 1;
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _saveTransaction,
        child: const Icon(Icons.add),
      ),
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
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          const SizedBox(height: 20),
                          ToggleButtons(
                            isSelected: [
                              _selectedMode == 0,
                              _selectedMode == 1,
                            ],
                            onPressed: (index) =>
                                setState(() => _selectedMode = index),
                            borderRadius: BorderRadius.circular(20),
                            selectedColor: Colors.white,
                            fillColor: Colors.blueAccent,
                            children: const [
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16),
                                child: Text('Pemasukan'),
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 16),
                                child: Text('Pengeluaran'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 30),
                          Column(
                            children: [
                              TextFormField(
                                controller: _dateController,
                                decoration: const InputDecoration(
                                  labelText: 'Tanggal',
                                  prefixIcon: Icon(Icons.date_range),
                                  filled: true,
                                  fillColor: Colors.white70,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(12),
                                    ),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                readOnly: true,
                                onTap: _presentDatePicker,
                                validator: (value) => value!.isEmpty
                                    ? 'Tanggal tidak boleh kosong'
                                    : null,
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _totalController,
                                decoration: const InputDecoration(
                                  labelText: 'Total',
                                  prefixIcon: Icon(Icons.attach_money),
                                  filled: true,
                                  fillColor: Colors.white70,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(12),
                                    ),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                keyboardType: TextInputType.number,
                                validator: (value) => value!.isEmpty
                                    ? 'Total tidak boleh kosong'
                                    : null,
                                onChanged: (value) {
                                  String cleanValue = value.replaceAll(
                                    RegExp(r'[^0-9]'),
                                    '',
                                  );
                                  if (cleanValue.isNotEmpty) {
                                    double parsedValue = double.parse(
                                      cleanValue,
                                    );
                                    String formattedValue = currencyFormatter
                                        .format(parsedValue);
                                    if (value != formattedValue) {
                                      _totalController.value = TextEditingValue(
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
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _categoryController,
                                decoration: _buildInputDecoration(
                                  'Kategori',
                                  Icons.category,
                                ),
                                readOnly: true,
                                onTap: _showCategoryPicker,
                                validator: (value) => value!.isEmpty
                                    ? 'Kategori tidak boleh kosong'
                                    : null,
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: _assetController,
                                decoration: _buildInputDecoration(
                                  'Aset',
                                  Icons.account_balance_wallet,
                                ),
                                readOnly: true,
                                onTap: _showAssetPicker,
                                validator: (value) => value!.isEmpty
                                    ? 'Aset tidak boleh kosong'
                                    : null,
                              ),
                              const SizedBox(height: 8),
                              _buildTextField(
                                _notesController,
                                'Catatan spesifik',
                                Icons.notes,
                                maxLines: 3,
                              ),
                              const SizedBox(height: 20),
                              if (isExpenseMode)
                                ElevatedButton.icon(
                                  onPressed: _scanNota,
                                  icon: const Icon(
                                    Icons.camera_alt,
                                    color: Colors.blueAccent,
                                  ),
                                  label: const Text(
                                    'Scan Nota',
                                    style: TextStyle(color: Colors.blueAccent),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    minimumSize: const Size(
                                      double.infinity,
                                      50,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          if (_isLoading)
                            const Padding(
                              padding: EdgeInsets.only(top: 20),
                              child: CircularProgressIndicator(),
                            ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboardType,
    int? maxLines = 1,
    Widget? suffixWidget,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          suffixIcon: suffixWidget != null
              ? Padding(padding: const EdgeInsets.all(8.0), child: suffixWidget)
              : null,
        ),
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: (value) =>
            value!.isEmpty ? '$label tidak boleh kosong' : null,
      ),
    );
  }

  InputDecoration _buildInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }
}
