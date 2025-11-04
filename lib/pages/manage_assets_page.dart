import 'package:flutter/material.dart';

class ManageAssetsPage extends StatefulWidget {
  final List<String> initialAssets;

  const ManageAssetsPage({super.key, required this.initialAssets});

  @override
  State<ManageAssetsPage> createState() => _ManageAssetsPageState();
}

class _ManageAssetsPageState extends State<ManageAssetsPage> {
  late List<String> _assets;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _assets = List<String>.from(widget.initialAssets);
  }

  void _showAddEditDialog({int? editIndex}) {
    final isEditing = editIndex != null;
    final nameController = TextEditingController(
      text: isEditing ? _assets[editIndex] : '',
    );

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(isEditing ? 'Edit Aset' : 'Aset Baru'),
          content: Form(
            key: _formKey,
            child: TextFormField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Nama Aset'),
              validator: (v) => v!.isEmpty ? 'Nama tidak boleh kosong' : null,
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
                    final newName = nameController.text;
                    if (isEditing) {
                      _assets[editIndex] = newName;
                    } else {
                      _assets.add(newName);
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
        title: const Text('Kelola Aset'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: () => Navigator.pop(context, _assets),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditDialog(),
        child: const Icon(Icons.add),
      ),
      body: ListView.builder(
        itemCount: _assets.length,
        itemBuilder: (context, index) {
          final assetName = _assets[index];
          return ListTile(
            title: Text(assetName),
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
                      _assets.removeAt(index);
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
