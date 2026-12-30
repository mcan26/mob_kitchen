import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/theme/mob_colors.dart';
import '../../../../core/theme/recipe_visuals.dart';
import '../../domain/entities/recipe.dart';

bool get _isTestEnvironment => Platform.environment.containsKey('FLUTTER_TEST');

/// High-performance, magazine-style culinary recipe card wrapped in a RepaintBoundary
/// with bounded GPU image decoding and zero expensive blur shadows during scroll.
class RecipeCard extends StatelessWidget {
  const RecipeCard({
    super.key,
    required this.recipe,
    required this.onTap,
    this.onFavoriteToggle,
  });

  final Recipe recipe;
  final VoidCallback onTap;
  final VoidCallback? onFavoriteToggle;

  @override
  Widget build(BuildContext context) {
    final isAi = !recipe.isBuiltIn &&
        (recipe.id.startsWith('ai_') ||
            recipe.id.startsWith('social_') ||
            recipe.sourceRecipeId != null);
    final isCustom = !recipe.isBuiltIn && !isAi;

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Material(
          color: MobColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: isAi
                  ? MobColors.primaryLight.withValues(alpha: 0.4)
                  : isCustom
                      ? MobColors.gold.withValues(alpha: 0.4)
                      : MobColors.border,
              width: !recipe.isBuiltIn ? 1.2 : 1.0,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CardHeroImage(
                  recipe: recipe,
                  isAi: isAi,
                  isCustom: isCustom,
                  onFavoriteToggle: onFavoriteToggle,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Text(
                        recipe.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: MobColors.textPrimary,
                          letterSpacing: -0.4,
                          height: 1.22,
                        ),
                      ),
                      const SizedBox(height: 5),

                      // Clean 2-line appetizing subtitle
                      Text(
                        recipe.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: MobColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Crisp inline metadata strip
                      Row(
                        children: [
                          _InlineStat(
                            icon: Icons.schedule_rounded,
                            label: '${recipe.totalTimeMinutes} min',
                            color: MobColors.gold,
                          ),
                          const _StatDot(),
                          _InlineStat(
                            icon: Icons.local_fire_department_rounded,
                            label: '${recipe.macros.kcal} kcal',
                            color: MobColors.primaryLight,
                          ),
                          const _StatDot(),
                          _InlineStat(
                            icon: Icons.fitness_center_rounded,
                            label: '${recipe.macros.proteinG}g protein',
                            color: MobColors.green,
                          ),
                          const Spacer(),
                          Text(
                            '${recipe.baseServings} Servings',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: MobColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      if (recipe.tags.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          children: recipe.tags.take(3).map((tag) {
                            return Text(
                              '#$tag',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: MobColors.textMuted,
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardHeroImage extends StatelessWidget {
  const _CardHeroImage({
    required this.recipe,
    required this.isAi,
    required this.isCustom,
    required this.onFavoriteToggle,
  });

  final Recipe recipe;
  final bool isAi;
  final bool isCustom;
  final VoidCallback? onFavoriteToggle;

  @override
  Widget build(BuildContext context) {
    final visual = RecipeVisuals.forRecipe(recipe);

    return SizedBox(
      height: 148,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!_isTestEnvironment &&
              visual.imageUrl != null &&
              visual.imageUrl!.isNotEmpty)
            Image.network(
              visual.imageUrl!,
              fit: BoxFit.cover,
              cacheWidth: 480,
              cacheHeight: 280,
              filterQuality: FilterQuality.low,
              gaplessPlayback: true,
              errorBuilder: (context, error, stackTrace) =>
                  _FallbackHeroGradient(visual: visual),
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return _FallbackHeroGradient(visual: visual);
              },
            )
          else
            _FallbackHeroGradient(visual: visual),

          // Editorial smooth dark vignette blending cleanly into card surface
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x66000000),
                  Color(0x00000000),
                  Color(0xCC1B1B22),
                ],
                stops: [0.0, 0.45, 1.0],
              ),
            ),
          ),

          // Top-left category / craft pill
          Positioned(
            left: 12,
            top: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isAi
                    ? const Color(0xD96A1B9A)
                    : isCustom
                        ? const Color(0xD9C86416)
                        : const Color(0xA60B0B0E),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isAi
                        ? Icons.auto_awesome_rounded
                        : isCustom
                            ? Icons.soup_kitchen_rounded
                            : visual.icon,
                    size: 13,
                    color: isAi || isCustom ? Colors.white : visual.accentColor,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    isAi
                        ? 'AI CHEF'
                        : isCustom
                            ? 'MY RECIPE'
                            : recipe.category.label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Top-right tactile favorite button
          Positioned(
            right: 10,
            top: 10,
            child: Material(
              color: const Color(0x990B0B0E),
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onFavoriteToggle,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    recipe.isFavorite
                        ? Icons.favorite
                        : Icons.favorite_border,
                    size: 20,
                    color: recipe.isFavorite ? MobColors.primary : Colors.white,
                  ),
                ),
              ),
            ),
          ),

          // Bottom-left craft badge & difficulty
          Positioned(
            left: 12,
            bottom: 10,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: visual.accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${visual.culinaryBadge} · ${recipe.difficulty.label}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: MobColors.textPrimary,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FallbackHeroGradient extends StatelessWidget {
  const _FallbackHeroGradient({required this.visual});
  final RecipeVisualSpec visual;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: visual.gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          visual.icon,
          size: 46,
          color: visual.accentColor.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}

class _InlineStat extends StatelessWidget {
  const _InlineStat({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: MobColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _StatDot extends StatelessWidget {
  const _StatDot();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 7),
      child: Text(
        '·',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w900,
          color: MobColors.textMuted,
        ),
      ),
    );
  }
}
