import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jejakas_app/image_services.dart';
import 'package:jejakas_app/platform_channel/native_auth.dart';
import 'package:jejakas_app/platform_channel/native_services.dart';

class EditProfilePage extends StatefulWidget {
  final Map<String, dynamic> initialData;
  final bool isEmailUser;
  const EditProfilePage({
    super.key,
    required this.initialData,
    required this.isEmailUser,
  });

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _firestoreServices = NativeService();
  final _authServices = NativeAuth();
  final _imageService = ImageServices();
  final _formKey = GlobalKey<FormState>();
  bool isLoading = false;
  String? _base64Image;
  XFile? _imageFile;

  late TextEditingController nameController;
  late TextEditingController ageController;
  late TextEditingController phoneController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(
      text: widget.initialData['name']?.toString() ?? '',
    );
    ageController = TextEditingController(
      text: widget.initialData['age']?.toString() ?? '',
    );
    phoneController = TextEditingController(
      text: widget.initialData['phone']?.toString() ?? '',
    );
    _base64Image = widget.initialData['profile_picture_base64']?.toString();
  }

  @override
  void dispose() {
    nameController.dispose();
    ageController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final pickedFile = await _imageService.pickImageFromGallery();
    if (pickedFile != null) {
      setState(() {
        _imageFile = pickedFile;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isLoading = true);
    try {
      String? newBase64Image = _base64Image;
      if (_imageFile != null) {
        newBase64Image = await _imageService.compressAndConvertToBase64(
          File(_imageFile!.path),
        );
      }

      final updatedData = {
        'name': nameController.text.trim(),
        'age': ageController.text.trim(),
        'phone': phoneController.text.trim(),
        'profile_picture_base64': newBase64Image,
      };
      await _firestoreServices.updateUserData(updatedData);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile berhasil diperbarui'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void _showUpdateCredentialsDialog() {
    final currentPassController = TextEditingController();
    final newEmailController = TextEditingController();
    final newPasswordController = TextEditingController();
    final dialogFormKey = GlobalKey<FormState>();
    bool isDialogLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                top: 20,
                left: 20,
                right: 20,
              ),
              child: Form(
                key: dialogFormKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Ubah Email/Password',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: currentPassController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password Saat Ini',
                        ),
                        validator: (v) =>
                            v!.isEmpty ? 'Password saat ini wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: newEmailController,
                        decoration: const InputDecoration(
                          labelText: 'Email Baru (Opsional)',
                        ),
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: newPasswordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password Baru (Opsional)',
                        ),
                        validator: (v) {
                          if (v!.isNotEmpty && v.length < 6) {
                            return 'Password minimal 6 karakter';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      if (isDialogLoading)
                        const CircularProgressIndicator()
                      else
                        ElevatedButton(
                          onPressed: () async {
                            if (!dialogFormKey.currentState!.validate()) return;
                            setDialogState(() => isDialogLoading = true);
                            try {
                              final newEmail = newEmailController.text.trim();
                              final newPass = newPasswordController.text;

                              await _authServices.updateCredentials(
                                currentPassword: currentPassController.text,
                                newEmail: newEmail,
                                newPassword: newPass,
                              );
                              if (context.mounted) {
                                Navigator.of(context).pop();
                                String successMessage =
                                    "Perubahan berhasil disimpan!";
                                if (newEmail.isNotEmpty) {
                                  successMessage =
                                      "Password diperbarui! Link verifikasi telah dikirim ke email baru Anda.";
                                } else if (newPass.isNotEmpty) {
                                  successMessage =
                                      "Password berhasil diperbarui!";
                                }
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(successMessage),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }
                            } on PlatformException catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(e.message ?? "Gagal"),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            } finally {
                              setDialogState(() => isDialogLoading = false);
                            }
                          },
                          child: const Text('Simpan Perubahan'),
                        ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6FC3F7), Color(0xFFC2FDFF)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 20.0,
              ),
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            Row(
                              children: [
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                  },
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(50, 30),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text(
                                    'Back',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.blueAccent,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'Edit Profile',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 30),
                            CircleAvatar(
                              radius: 50,
                              backgroundColor: Colors.white,
                              backgroundImage: _imageFile != null
                                  ? FileImage(File(_imageFile!.path))
                                  : (_base64Image != null &&
                                                _base64Image!.isNotEmpty
                                            ? MemoryImage(
                                                base64Decode(_base64Image!),
                                              )
                                            : null)
                                        as ImageProvider?,
                              child:
                                  (_imageFile == null &&
                                      (_base64Image == null ||
                                          _base64Image!.isEmpty))
                                  ? const Icon(
                                      Icons.person,
                                      size: 60,
                                      color: Colors.grey,
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: _pickImage,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              child: const Text(
                                'Change Profile Picture',
                                style: TextStyle(color: Colors.black),
                              ),
                            ),
                            const SizedBox(height: 30),
                            TextFormField(
                              controller: nameController,
                              decoration: _buildInputDecoration('Nama'),
                              validator: (v) =>
                                  v!.isEmpty ? 'Nama tidak boleh kosong' : null,
                            ),
                            const SizedBox(height: 20),
                            TextFormField(
                              controller: ageController,
                              decoration: _buildInputDecoration('Umur'),
                              keyboardType: TextInputType.number,
                              validator: (v) =>
                                  v!.isEmpty ? 'Umur tidak boleh kosong' : null,
                            ),
                            const SizedBox(height: 20),
                            TextFormField(
                              controller: phoneController,
                              decoration: _buildInputDecoration('Nomor HP'),
                              keyboardType: TextInputType.number,
                              validator: (v) => v!.isEmpty
                                  ? 'Nomor HP tidak boleh kosong'
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (widget.isEmailUser)
                    TextButton(
                      onPressed: _showUpdateCredentialsDialog,
                      child: const Text(
                        'Ubah Email/Password',
                        style: TextStyle(color: Colors.black),
                      ),
                    ),
                  if (!widget.isEmailUser) const SizedBox(height: 48),
                  const SizedBox(height: 12),
                  isLoading
                      ? const CircularProgressIndicator()
                      : ElevatedButton(
                          onPressed: _saveProfile,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            minimumSize: const Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                          child: const Text(
                            'Save Profile',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _buildInputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.black54),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(25),
        borderSide: BorderSide.none,
      ),
    );
  }
}
