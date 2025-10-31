import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jejakas_app/pages/edit_profile_page.dart';
import 'package:jejakas_app/platform_channel/native_auth.dart';
import 'package:jejakas_app/platform_channel/native_services.dart';

class UserPage extends StatefulWidget {
  const UserPage({super.key});

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  final NativeService _nativeService = NativeService();
  final NativeAuth _nativeAuth = NativeAuth();
  Map<String, dynamic>? userData;
  bool isLoading = true;
  bool isEmailUser = false;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    final wrappedData = await _nativeService.getUserData();

    if (mounted) {
      setState(() {
        if (wrappedData != null && wrappedData['userData'] != null) {
          userData = Map<String, dynamic>.from(wrappedData['userData']);
          isEmailUser = (wrappedData['isEmailUser'] as bool?) ?? false;
        } else {
          userData = null;
          isEmailUser = false;
        }
        isLoading = false;
      });
    }
  }

  void _navigateToEditProfile() async {
    if (userData == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            EditProfilePage(initialData: userData!, isEmailUser: isEmailUser),
      ),
    );
    setState(() {
      isLoading = true;
    });
    _fetchUserData();
  }

  Future<void> _handleLogout() async {
    await _nativeAuth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (mounted) {
      Navigator.of(
        context,
      ).pushNamedAndRemoveUntil('/', (Route<dynamic> route) => false);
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
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  )
                : _buildProfileContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileContent() {
    if (userData == null) {
      return const Center(
        child: Text(
          'Gagal memuat data pengguna.',
          style: TextStyle(color: Colors.white),
        ),
      );
    }
    final profileImageBase64 = userData!['profile_picture_base64'] as String?;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
      child: Column(
        children: [
          const SizedBox(height: 55),
          Row(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: Colors.white,
                backgroundImage:
                    (profileImageBase64 != null &&
                        profileImageBase64.isNotEmpty)
                    ? MemoryImage(base64Decode(profileImageBase64))
                    : null,
                child:
                    (profileImageBase64 == null || profileImageBase64.isEmpty)
                    ? const Icon(Icons.person, size: 50, color: Colors.grey)
                    : null,
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  children: [
                    _buildInfoCard(userData!['name'] ?? '...'),
                    const SizedBox(height: 12),
                    _buildInfoCard('${userData!['age'] ?? '?'} tahun'),
                    const SizedBox(height: 12),
                    _buildInfoCard(userData!['phone'] ?? '...'),
                    const SizedBox(height: 12),
                    _buildInfoCard(userData!['email'] ?? '...'),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: _navigateToEditProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            child: const Text(
              'Edit Profile',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _handleLogout,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.red,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            child: const Text(
              'Logout',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.89),
        borderRadius: BorderRadius.circular(20),
      ),
      width: double.infinity,
      child: Text(
        text,
        style: const TextStyle(color: Colors.black, fontSize: 16),
        textAlign: TextAlign.center,
      ),
    );
  }
}
