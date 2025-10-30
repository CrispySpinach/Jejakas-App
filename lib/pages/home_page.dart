import 'package:flutter/material.dart';

// Halaman-halaman
class EntryScreen extends StatelessWidget {
  Widget build(BuildContext context) => Center(
    child: Text('Halaman Transaksi', style: TextStyle(color: Colors.white)),
  );
}

class ReportScreen extends StatelessWidget {
  Widget build(BuildContext context) => Center(
    child: Text('Halaman Statistik', style: TextStyle(color: Colors.white)),
  );
}

class ProfileScreen extends StatelessWidget {
  Widget build(BuildContext context) => Center(
    child: Text('Halaman Profil', style: TextStyle(color: Colors.white)),
  );
}

class HomeContentScreen extends StatelessWidget {
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        SizedBox(height: 200), // Untuk jarak dari appbar
      ],
    ),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  // Daftar halaman/konten untuk BottomNavigationBar
  static final List<Widget> _widgetOptions = <Widget>[
    HomeContentScreen(), // Index 0: Home
    EntryScreen(), // Index 1: Transaksi
    ReportScreen(), // Index 2: Statistik
    ProfileScreen(), // Index 3: profil
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Latar Belakang Gradien
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6FC3F7), Color(0xFFC2FDFF)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          // Isi Halaman di atas Gradien
          Column(
            children: [
              // 2. AppBar kustom untuk menyesuaikan tampilan gambar kamu
              AppBar(
                backgroundColor: Colors.transparent, // Jadikan transparan
                elevation: 0,
                toolbarHeight: 100,
                title: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'NOV 2025',
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          // search
                          icon: Icon(Icons.search, color: Colors.black),
                          onPressed: () {},
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 4.0,
                      ), // Beri sedikit jarak vertikal
                      child: Container(
                        height: 2.0, // Ketebalan garis
                        color: Colors.black.withOpacity(
                          0.3,
                        ), // Warna garis (abu-abu tipis)
                      ),
                    ),

                    SizedBox(height: 0),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Text(
                          'pendapatan',
                          style: TextStyle(color: Colors.black),
                        ),
                        Text(
                          'pengeluaran',
                          style: TextStyle(color: Colors.black),
                        ),
                        Text('Total', style: TextStyle(color: Colors.black)),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        top: 4.0,
                        bottom: 8.0,
                      ), // Padding di atas dan bawah garis
                      child: Container(
                        height: 2.0, // Ketebalan garis
                        color: Colors.black.withOpacity(0.3),
                      ),
                    ),
                  ],
                ),
              ),

              // 3. Isi Halaman (Body)
              Expanded(child: _widgetOptions.elementAt(_selectedIndex)),
            ],
          ),
        ],
      ),

      // 4. Bottom Navigation Bar
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.edit_note_outlined),
            label: 'Transaksi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Statistik',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blueAccent,
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
