import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/mob_colors.dart';
import '../../cooking/providers/cook_timer_provider.dart';
import '../domain/entities/recipe.dart';
import '../domain/entities/recipe_enums.dart';
import '../providers/recipe_providers.dart';
import 'widgets/recipe_card.dart';

enum RecipeFilter {
  all('All'),
  myRecipes('My Recipes'),
  onePot('One-Pan'),
  quick('Quick (≤ 25 min)'),
  highProtein('High Protein'),
  budget('Budget Friendly'),
  aiGenerated('AI Recipes'),
  favorites('Favorites');

  const RecipeFilter(this.label);
  final String label;
}

class DiscoveryFeedScreen extends ConsumerStatefulWidget {
  const DiscoveryFeedScreen({super.key});

  @override
  ConsumerState<DiscoveryFeedScreen> createState() => _DiscoveryFeedScreenState();
}

class _DiscoveryFeedScreenState extends ConsumerState<DiscoveryFeedScreen> {
  String _searchQuery = '';
  RecipeFilter _selectedFilter = RecipeFilter.all;
  final TextEditingController _searchController = TextEditingController();

  List<Recipe>? _lastSourceRecipes;
  String? _lastQuery;
  RecipeFilter? _lastFilter;
  List<Recipe> _cachedFiltered = const [];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Recipe> _filterRecipes(List<Recipe> all) {
    if (identical(all, _lastSourceRecipes) &&
        _searchQuery == _lastQuery &&
        _selectedFilter == _lastFilter) {
      return _cachedFiltered;
    }
    var list = all;

    switch (_selectedFilter) {
      case RecipeFilter.all:
        break;
      case RecipeFilter.myRecipes:
        list = list
            .where((r) =>
                !r.isBuiltIn &&
                !r.id.startsWith('ai_') &&
                !r.id.startsWith('social_'))
            .toList();
      case RecipeFilter.onePot:
        list = list.where((r) => r.category == RecipeCategory.onePot).toList();
      case RecipeFilter.quick:
        list = list.where((r) => r.totalTimeMinutes <= 25).toList();
      case RecipeFilter.highProtein:
        list = list.where((r) => r.macros.proteinG >= 30).toList();
      case RecipeFilter.budget:
        list = list.where((r) => r.category == RecipeCategory.budget).toList();
      case RecipeFilter.aiGenerated:
        list = list
            .where((r) =>
                !r.isBuiltIn &&
                (r.id.startsWith('ai_') ||
                    r.id.startsWith('social_') ||
                    r.sourceRecipeId != null))
            .toList();
      case RecipeFilter.favorites:
        list = list.where((r) => r.isFavorite).toList();
    }

    if (_searchQuery.trim().isNotEmpty) {
      final query = _searchQuery.trim().toLowerCase();
      list = list.where((r) {
        final matchesTitle = r.title.toLowerCase().contains(query);
        final matchesSubtitle = r.subtitle.toLowerCase().contains(query);
        final matchesIngredient =
            r.ingredients.any((i) => i.name.toLowerCase().contains(query));
        final matchesTag = r.tags.any((t) => t.toLowerCase().contains(query));
        return matchesTitle || matchesSubtitle || matchesIngredient || matchesTag;
      }).toList();
    }

    _lastSourceRecipes = all;
    _lastQuery = _searchQuery;
    _lastFilter = _selectedFilter;
    _cachedFiltered = list;
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final recipesAsync = ref.watch(allRecipesProvider);

    return Scaffold(
      backgroundColor: MobColors.background,
      body: SafeArea(
        bottom: false,
        child: recipesAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: MobColors.primary),
          ),
          error: (err, stack) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Error loading catalog: $err',
                style: const TextStyle(color: MobColors.red),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (allRecipes) {
            final filtered = _filterRecipes(allRecipes);

            return CustomScrollView(
              cacheExtent: 280,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                // 1. Minimal Editorial Top Bar
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: MobColors.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.local_fire_department_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 11),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'SimmerLink',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w900,
                                      color: MobColors.textPrimary,
                                      letterSpacing: -0.6,
                                      height: 1.1,
                                    ),
                                  ),
                                  Text(
                                    'Smart Kitchen & Recipes',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: MobColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _HeaderPillButton(
                              icon: Icons.add_rounded,
                              label: 'New',
                              accent: MobColors.primaryLight,
                              onTap: () => context.push(AppRoutes.createRecipe),
                            ),
                            const SizedBox(width: 8),
                            _HeaderPillButton(
                              icon: Icons.auto_awesome_rounded,
                              label: 'AI Chef',
                              filled: true,
                              accent: MobColors.primary,
                              onTap: () =>
                                  context.push(AppRoutes.pantryGenerator),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Active Cooking Timers Banner (visible when any timer is active)
                        const _HomeActiveTimersBanner(),

                        // Search Bar (flat, crisp, zero expensive shadow)
                        TextField(
                          controller: _searchController,
                          style: const TextStyle(
                            color: MobColors.textPrimary,
                            fontSize: 14,
                          ),
                          onChanged: (val) =>
                              setState(() => _searchQuery = val),
                          decoration: InputDecoration(
                            hintText: 'Search recipes, ingredients or tags...',
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: MobColors.textSecondary,
                              size: 20,
                            ),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.close,
                                      size: 18,
                                      color: MobColors.textMuted,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 2. Filter Chips (lightweight, crisp)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: RecipeFilter.values.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final filter = RecipeFilter.values[i];
                        final isSelected = _selectedFilter == filter;
                        return Center(
                          child: InkWell(
                            onTap: () =>
                                setState(() => _selectedFilter = filter),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? MobColors.primary
                                    : MobColors.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? MobColors.primary
                                      : MobColors.border,
                                ),
                              ),
                              child: Text(
                                filter.label,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? Colors.white
                                      : MobColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // 3. Section Header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: Row(
                      children: [
                        Text(
                          _selectedFilter.label,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: MobColors.textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${filtered.length} recipes',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: MobColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 4. Recipe Feed or Empty State
                if (filtered.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.search_off_rounded,
                              size: 48,
                              color: MobColors.textMuted,
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'No recipes found matching your criteria',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: MobColors.textPrimary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Try another keyword or create a custom recipe.',
                              style: TextStyle(
                                fontSize: 13,
                                color: MobColors.textSecondary,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              alignment: WrapAlignment.center,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      context.push(AppRoutes.createRecipe),
                                  icon: const Icon(
                                    Icons.add_rounded,
                                    size: 18,
                                    color: MobColors.primaryLight,
                                  ),
                                  label: const Text('Create Recipe'),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () =>
                                      context.push(AppRoutes.pantryGenerator),
                                  icon: const Icon(Icons.auto_awesome, size: 18),
                                  label: const Text('Generate from Fridge'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final recipe = filtered[index];
                          return RecipeCard(
                            key: ValueKey(recipe.id),
                            recipe: recipe,
                            onTap: () => context.push('/recipe/${recipe.id}'),
                            onFavoriteToggle: () {
                              ref
                                  .read(recipeRepositoryProvider)
                                  .toggleFavorite(recipe.id);
                            },
                          );
                        },
                        childCount: filtered.length,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: MobColors.surface,
          border: Border(top: BorderSide(color: MobColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                _BottomNavItem(
                  icon: Icons.explore_rounded,
                  label: 'Discover',
                  selected: true,
                  onTap: () {},
                ),
                _BottomNavItem(
                  icon: Icons.bluetooth_connected_rounded,
                  label: 'Appliances',
                  selected: false,
                  onTap: () => context.push(
                    '${AppRoutes.wirelessHub}?tab=appliances',
                  ),
                ),
                _BottomNavItem(
                  icon: Icons.bolt_rounded,
                  label: 'Import',
                  selected: false,
                  onTap: () => context.push(
                    '${AppRoutes.pantryGenerator}?mode=social',
                  ),
                ),
                _BottomNavItem(
                  icon: Icons.shopping_cart_outlined,
                  label: 'Market',
                  selected: false,
                  onTap: () => context.push(AppRoutes.supermarket),
                ),
                _BottomNavItem(
                  icon: Icons.tune_rounded,
                  label: 'Profile',
                  selected: false,
                  onTap: () => context.push(AppRoutes.profile),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderPillButton extends StatelessWidget {
  const _HeaderPillButton({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? accent : MobColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: filled ? accent : MobColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: filled ? Colors.white : accent),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: filled ? Colors.white : MobColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? MobColors.primaryLight : MobColors.textSecondary;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeActiveTimersBanner extends ConsumerWidget {
  const _HomeActiveTimersBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timers = ref.watch(cookTimersProvider);
    if (timers.isEmpty) return const SizedBox.shrink();

    final timerList = timers.values.toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: MobColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MobColors.goldBorder.withValues(alpha: 0.65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.timer_outlined, size: 16, color: MobColors.gold),
              const SizedBox(width: 6),
              Text(
                'Active Timers (${timerList.length})',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: MobColors.gold,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: timerList.map((timer) {
                final isFinished = timer.isFinished;
                final isRunning = timer.isRunning;
                final titleText = (timer.recipeTitle != null && timer.recipeTitle!.isNotEmpty)
                    ? '${timer.recipeTitle} · Step ${timer.stepNumber}: ${timer.label}'
                    : 'Step ${timer.stepNumber}: ${timer.label}';

                return InkWell(
                  onTap: timer.recipeId != null
                      ? () => context.push('/cook/${timer.recipeId}')
                      : null,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: isFinished
                          ? MobColors.green.withValues(alpha: 0.16)
                          : isRunning
                              ? MobColors.goldSurface
                              : MobColors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isFinished
                            ? MobColors.green
                            : isRunning
                                ? MobColors.gold
                                : MobColors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isFinished
                              ? Icons.check_circle
                              : isRunning
                                  ? Icons.timer
                                  : Icons.pause_circle_outline,
                          size: 15,
                          color: isFinished
                              ? MobColors.green
                              : isRunning
                                  ? MobColors.gold
                                  : MobColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 180),
                          child: Text(
                            titleText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: MobColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isFinished ? 'Done!' : timer.formattedRemaining,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: isFinished ? MobColors.green : MobColors.gold,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (!isFinished) ...[
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: () {
                              ref.read(cookTimersProvider.notifier).startOrToggleTimer(
                                    stepNumber: timer.stepNumber,
                                    label: timer.label,
                                    durationSeconds: timer.totalSeconds,
                                    recipeId: timer.recipeId,
                                    recipeTitle: timer.recipeTitle,
                                  );
                            },
                            child: Icon(
                              isRunning ? Icons.pause : Icons.play_arrow,
                              size: 16,
                              color: MobColors.textPrimary,
                            ),
                          ),
                        ],
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: () {
                            ref.read(cookTimersProvider.notifier).removeTimer(timer.id);
                          },
                          child: const Icon(
                            Icons.close,
                            size: 14,
                            color: MobColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
