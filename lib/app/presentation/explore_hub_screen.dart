// lib/app/presentation/explore_hub_screen.dart
import 'package:flutter/material.dart';
import 'package:sakina_app/app/app_router.dart';
import 'package:sakina_app/app/theme/app_colors.dart';
import 'package:sakina_app/app/widgets/sakina_transitions.dart';

class ExploreHubScreen extends StatelessWidget {
  const ExploreHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = <_HubItem>[
      const _HubItem(
        title: 'الأحاديث وقصص الخير',
        subtitle: 'تطبيق يومي ومكتبة موثقة بدون نت',
        icon: Icons.auto_stories_rounded,
        route: AppRoutes.hadith,
        color: AppColors.emeraldDark,
        badge: 'جديد',
      ),
      const _HubItem(
        title: 'المساجد القريبة',
        subtitle: 'أوفلاين كاش وتحديد نطاق 1/3/5 كم',
        icon: Icons.mosque_rounded,
        route: AppRoutes.mosques,
        color: Color(0xFF1F6E8C),
        badge: 'GPS',
      ),
      const _HubItem(
        title: 'اتجاه القبلة',
        subtitle: 'بوصلة دقيقة مرتبطة بموقعك',
        icon: Icons.explore_rounded,
        route: AppRoutes.qibla,
        color: AppColors.gold,
      ),
      const _HubItem(
        title: 'المسبحة الإلكترونية',
        subtitle: 'عداد تسبيح ذكي وحفظ الورد',
        icon: Icons.repeat_rounded,
        route: AppRoutes.tasbeeh,
        color: AppColors.emerald,
      ),
      const _HubItem(
        title: 'العلامات المرجعية',
        subtitle: 'رجوع سريع لآخر الآيات المحفوظة',
        icon: Icons.bookmark_rounded,
        route: AppRoutes.bookmarks,
        color: Color(0xFF6B4E9B),
      ),
      const _HubItem(
        title: 'حسابي والإعدادات',
        subtitle: 'المظهر، الإشعارات، والمزامنة',
        icon: Icons.person_rounded,
        route: AppRoutes.profile,
        color: Color(0xFF4B5E6D),
      ),
    ];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 158,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(gradient: AppColors.heroGradient),
                padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset(
                            'assets/images/app_icon.png',
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'استكشف سكينة',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'كل أدواتك اليومية في مكان واحد هادئ',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.0,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final item = items[index];
                  return AnimatedSakinaCard(
                    onTap: () => Navigator.of(context).pushNamed(item.route),
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isDark ? AppColors.dividerDark : AppColors.divider,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: item.color.withOpacity(isDark ? 0.25 : 0.12),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(item.icon, color: item.color, size: 25),
                              ),
                              const Spacer(),
                              if (item.badge != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.golden.withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    item.badge!,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.gold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            item.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                childCount: items.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HubItem {
  const _HubItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.route,
    required this.color,
    this.badge,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final Color color;
  final String? badge;
}
