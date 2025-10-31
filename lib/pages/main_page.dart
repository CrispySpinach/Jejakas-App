import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:jejakas_app/navbar_page/home_page.dart';
import 'package:jejakas_app/navbar_page/statistics_page.dart';
import 'package:jejakas_app/navbar_page/transaction_page.dart';
import 'package:jejakas_app/navbar_page/user_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int selectedIndex = 0;

  static final List<Widget> widgetOptions = <Widget>[
    const HomePage(),
    const TransactionPage(),
    const StatisticsPage(),
    const UserPage(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widgetOptions.elementAt(selectedIndex),
      bottomNavigationBar: BottomNavigationBar(
        items: <BottomNavigationBarItem>[
          _buildNavItem('assets/navbar/home.svg', 0),
          _buildNavItem('assets/navbar/book.svg', 1),
          _buildNavItem('assets/navbar/chart.svg', 2),
          _buildNavItem('assets/navbar/user.svg', 3),
        ],
        currentIndex: selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        backgroundColor: Colors.white,
        elevation: 5,
      ),
    );
  }

  BottomNavigationBarItem _buildNavItem(String svgPath, int index) {
    return BottomNavigationBarItem(
      icon: SvgPicture.asset(
        svgPath,
        height: 24,
        colorFilter: ColorFilter.mode(Colors.grey.shade600, BlendMode.srcIn),
      ),
      activeIcon: SvgPicture.asset(
        svgPath,
        height: 24,
        colorFilter: const ColorFilter.mode(Colors.blueAccent, BlendMode.srcIn),
      ),
      label: '',
    );
  }
}
