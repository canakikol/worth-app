import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../data/db_helper.dart';
import '../data/db_events.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  int total = 0;
  int learned = 0;
  int review = 0;

  int streak = 3; // şimdilik sabit
  int trophy = 0;

  List<String> todayLearned = [];
  List<String> reviewWords = [];

  bool loading = true;

  static const int _todayTarget = 10;

  @override
  void initState() {
    super.initState();
    _loadStats();
    dbChangeNotifier.addListener(_reloadStats);
  }

  void _reloadStats() {
    _loadStats();
  }

  @override
  void dispose() {
    dbChangeNotifier.removeListener(_reloadStats);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final totalWords = await DBHelper.getTotalWords();
    final learnedCount = await DBHelper.getLearnedCount();
    final reviewCount = await DBHelper.getNeedsReviewCount();
    final todayWords = await DBHelper.getTodayLearnedWords();
    final trophyCount = await DBHelper.getTrophyCount();

    final allWords = await DBHelper.getAllWords();
    final reviewList = allWords
        .where((e) => e['is_learned'] == 0)
        .map((e) => e['word'].toString())
        .toList();

    if (!mounted) return;

    setState(() {
      total = totalWords;
      learned = learnedCount;
      review = reviewCount;
      todayLearned = todayWords.take(5).toList();
      reviewWords = reviewList.take(5).toList();
      trophy = trophyCount;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      backgroundColor: AppColors.gradientTop,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 🔥 PREMIUM TOP BAR
              _PremiumTopBar(streak: streak, trophy: trophy),

              const SizedBox(height: 24),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                children: [
                  _StatTile(
                    icon: Icons.menu_book_rounded,
                    label: 'Toplam Kelime',
                    value: total.toString(),
                  ),
                  _StatTile(
                    icon: Icons.check_circle_outline,
                    label: 'Öğrenilen',
                    value: learned.toString(),
                  ),
                  _StatTile(
                    icon: Icons.refresh_rounded,
                    label: 'Tekrar Gereken',
                    value: review.toString(),
                  ),
                  _GoalTile(
                    current: learned.clamp(0, _todayTarget),
                    target: _todayTarget,
                  ),
                ],
              ),

              const SizedBox(height: 24),

              _WordListCard(
                title: 'Bugün Öğrenilen Kelimeler',
                words: todayLearned,
              ),

              const SizedBox(height: 16),

              _WordListCard(
                title: 'Tekrar Çalışılacak Kelimeler',
                words: reviewWords,
              ),

              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.redAccent.withOpacity(0.85),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () async {
                    await DBHelper.resetAll();
                    await _loadStats();
                  },
                  child: const Text(
                    'Statları Sıfırla (Test)',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ===================== PREMIUM TOP BAR =====================

class _PremiumTopBar extends StatelessWidget {
  final int streak;
  final int trophy;

  const _PremiumTopBar({
    required this.streak,
    required this.trophy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withOpacity(0.95),
            AppColors.primary.withOpacity(0.75),
          ],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.4),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          _TopBadge(
            emoji: '🔥',
            label: 'Streak',
            value: streak.toString(),
          ),
          const SizedBox(width: 18),
          _TopBadge(
            emoji: '🏆',
            label: 'Kupa',
            value: trophy.toString(),
          ),
        ],
      ),
    );
  }
}

class _TopBadge extends StatelessWidget {
  final String emoji;
  final String label;
  final String value;

  const _TopBadge({
    required this.emoji,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.18),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// ===================== STAT TILE =====================

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}

/// ===================== GOAL TILE =====================

class _GoalTile extends StatelessWidget {
  final int current;
  final int target;

  const _GoalTile({
    required this.current,
    required this.target,
  });

  @override
  Widget build(BuildContext context) {
    final progress = target == 0 ? 0.0 : current / target;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Bugünkü Hedef', style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          Text(
            '$current / $target',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: Colors.grey.shade200,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

/// ===================== WORD LIST CARD =====================

class _WordListCard extends StatelessWidget {
  final String title;
  final List<String> words;

  const _WordListCard({
    required this.title,
    required this.words,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: words.isEmpty
                ? const [
              Text(
                'Henüz yok',
                style: TextStyle(color: Colors.grey),
              ),
            ]
                : words
                .map(
                  (w) => Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(w),
              ),
            )
                .toList(),
          ),
        ],
      ),
    );
  }
}
