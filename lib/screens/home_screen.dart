import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../theme/app_colors.dart';
import 'word_search_screen.dart';
import 'flashcards_screen.dart';
import 'games_screen.dart';
import 'stats_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    WordSearchScreen(),
    FlashcardsScreen(),
    GamesScreen(),
    StatsScreen(),
  ];

  String _titleForIndex(int index) {
    switch (index) {
      case 0:
        return ''; // Ana sayfada görünmeyecek
      case 1:
        return 'Kelimeler';
      case 2:
        return 'Oyunlar';
      case 3:
        return 'İstatistikler';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gradientTop,

      // ✅ SADECE ANA SAYFADA APPBAR YOK
      appBar: _currentIndex == 0
          ? null
          : AppBar(
        backgroundColor: AppColors.gradientTop,
        elevation: 0,
        title: Text(
          _titleForIndex(_currentIndex),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.textTitle,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Çıkış Yap',
            icon: const Icon(Icons.logout),
            color: AppColors.textSecondary,
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),

      // ✅ SAYFALAR AYNI
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),

      // ✅ ALT NAV AYNI
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index == _currentIndex) return;
          setState(() => _currentIndex = index);
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Ana Sayfa',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark_outline),
            label: 'Kelimeler',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.videogame_asset_outlined),
            label: 'Oyunlar',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_rounded),
            label: 'İstatistikler',
          ),
        ],
      ),
    );
  }
}
