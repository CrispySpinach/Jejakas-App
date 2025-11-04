import 'package:flutter/material.dart';

class ManageCategoriesPage extends StatefulWidget {
  final List<Map<String, String>> initialCategories;

  const ManageCategoriesPage({super.key, required this.initialCategories});

  @override
  State<ManageCategoriesPage> createState() => _ManageCategoriesPageState();
}

class _ManageCategoriesPageState extends State<ManageCategoriesPage> {
  late List<Map<String, String>> _categories;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _categories = List<Map<String, String>>.from(widget.initialCategories);
  }

  void _showAddEditDialog({int? editIndex}) {
    final isEditing = editIndex != null;
    final category = isEditing ? _categories[editIndex] : null;

    final iconController = TextEditingController(
      text: isEditing ? category!['icon'] : '',
    );
    final nameController = TextEditingController(
      text: isEditing ? category!['name'] : '',
    );

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(isEditing ? 'Edit Kategori' : 'Kategori Baru'),
          content: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: iconController,
                  decoration: const InputDecoration(
                    labelText: 'Ikon (contoh: 🍜)',
                  ),
                ),
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nama Kategori'),
                  validator: (v) =>
                      v!.isEmpty ? 'Nama tidak boleh kosong' : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (_formKey.currentState!.validate()) {
                  setState(() {
                    final newCategory = {
                      'icon': iconController.text,
                      'name': nameController.text,
                    };
                    if (isEditing) {
                      _categories[editIndex] = newCategory;
                    } else {
                      _categories.add(newCategory);
                    }
                  });
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Kategori'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: () => Navigator.pop(context, _categories),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(),
        child: const Icon(Icons.add),
      ),
      body: ListView.builder(
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          return ListTile(
            leading: Text(
              category['icon']!,
              style: const TextStyle(fontSize: 24),
            ),
            title: Text(category['name']!),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.grey),
                  onPressed: () => _showAddEditDialog(editIndex: index),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () {
                    setState(() {
                      _categories.removeAt(index);
                    });
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
