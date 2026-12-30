// lib/app/app_router.dart
import 'package:flutter/material.dart';
import 'package:sakina_app/app/presentation/explore_hub_screen.dart';
import 'package:sakina_app/app/presentation/splash_screen.dart';
import 'package:sakina_app/app/widgets/floating_nav_bar.dart';
import 'package:sakina_app/app/widgets/sakina_transitions.dart';
import 'package:sakina_app/features/account/presentation/login_screen.dart';
import 'package:sakina_app/features/account/presentation/profile_screen.dart';
import 'package:sakina_app/features/azkar/presentation/azkar_screen.dart';
import 'package:sakina_app/features/azkar/presentation/tasbeeh_screen.dart';
import 'package:sakina_app/features/community/presentation/community_screen.dart';
import 'package:sakina_app/features/community/presentation/free_find_friends_screen.dart';
import 'package:sakina_app/features/hadith/presentation/hadith_screen.dart';
import 'package:sakina_app/features/mosques/presentation/mosques_screen.dart';
import 'package:sakina_app/features/prayer/presentation/prayer_times_screen.dart';
import 'package:sakina_app/features/prayer/presentation/qibla_screen.dart';
import 'package:sakina_app/features/quran/presentation/bookmarks_screen.dart';
import 'package:sakina_app/features/quran/presentation/surahs_list_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String home = '/';
  static const String quran = '/quran';
  static const String bookmarks = '/quran/bookmarks';
  static const String prayer = '/prayer';
  static const String qibla = '/prayer/qibla';
  static const String azkar = '/azkar';
  static const String tasbeeh = '/azkar/tasbeeh';
  static const String hadith = '/hadith';
  static const String mosques = '/mosques';
  static const String community = '/community';
  static const String freeFriends = '/community/find-free';
  static const String profile = '/account/profile';
  static const String login = '/account/login';
}

class AppRouter {
  AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.splash:
        return SakinaPageRoute(settings: settings, builder: (_) => const SplashScreen());
      case AppRoutes.home:
        return SakinaPageRoute(settings: settings, builder: (_) => const HomeShell());
      case AppRoutes.quran:
        return SakinaPageRoute(settings: settings, builder: (_) => const SurahsListScreen());
      case AppRoutes.bookmarks:
        return SakinaPageRoute(settings: settings, builder: (_) => const BookmarksScreen());
      case AppRoutes.prayer:
        return SakinaPageRoute(settings: settings, builder: (_) => const PrayerTimesScreen());
      case AppRoutes.qibla:
        return SakinaPageRoute(settings: settings, builder: (_) => const QiblaScreen());
      case AppRoutes.azkar:
        return SakinaPageRoute(settings: settings, builder: (_) => const AzkarScreen());
      case AppRoutes.tasbeeh:
        return SakinaPageRoute(settings: settings, builder: (_) => const TasbeehScreen());
      case AppRoutes.hadith:
        return SakinaPageRoute(settings: settings, builder: (_) => const HadithScreen());
      case AppRoutes.mosques:
        return SakinaPageRoute(settings: settings, builder: (_) => const MosquesScreen());
      case AppRoutes.community:
        return SakinaPageRoute(settings: settings, builder: (_) => const CommunityScreen());
      case AppRoutes.freeFriends:
        return SakinaPageRoute(settings: settings, builder: (_) => const FreeFindFriendsScreen());
      case AppRoutes.profile:
        return SakinaPageRoute(settings: settings, builder: (_) => const ProfileScreen());
      case AppRoutes.login:
        return SakinaPageRoute(settings: settings, builder: (_) => const LoginScreen());
      default:
        return SakinaPageRoute(settings: settings, builder: (_) => const HomeShell());
    }
  }
}

typedef HomeScreen = HomeShell;

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  static const List<SakinaNavItem> _navItems = [
    SakinaNavItem(
      label: 'القرآن',
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
    ),
    SakinaNavItem(
      label: 'الصلاة',
      icon: Icons.access_time_outlined,
      activeIcon: Icons.access_time_filled_rounded,
    ),
    SakinaNavItem(
      label: 'الأذكار',
      icon: Icons.wb_sunny_outlined,
      activeIcon: Icons.wb_sunny_rounded,
    ),
    SakinaNavItem(
      label: 'المجتمع',
      icon: Icons.groups_outlined,
      activeIcon: Icons.groups_rounded,
    ),
    SakinaNavItem(
      label: 'المزيد',
      icon: Icons.grid_view_outlined,
      activeIcon: Icons.grid_view_rounded,
    ),
  ];

  final List<Widget> _tabs = const [
    SurahsListScreen(),
    PrayerTimesScreen(),
    AzkarScreen(),
    CommunityScreen(),
    ExploreHubScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.99, end: 1.0).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey(_currentIndex),
          child: _tabs[_currentIndex],
        ),
      ),
      bottomNavigationBar: FloatingSakinaNavBar(
        items: _navItems,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}
