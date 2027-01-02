import 'package:flutter/material.dart';

import '../../features/profile/domain/entities/personal_taste_profile.dart';
import '../../features/recipes/domain/entities/recipe.dart';
import '../../features/recipes/domain/entities/recipe_enums.dart';

/// Editorial culinary visual specification for recipes, photography, and category themes.
class RecipeVisualSpec {
  const RecipeVisualSpec({
    required this.gradientColors,
    required this.accentColor,
    required this.dishEmoji,
    required this.culinaryBadge,
    required this.icon,
    this.imageUrl,
  });

  final List<Color> gradientColors;
  final Color accentColor;
  final String dishEmoji;
  final String culinaryBadge;
  final IconData icon;
  final String? imageUrl;
}

abstract final class RecipeVisuals {
  static RecipeVisualSpec forRecipe(Recipe recipe) {
    switch (recipe.id) {
      case 'mob_classic_001':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF4A2511), Color(0xFF281815), Color(0xFF15151C)],
          accentColor: Color(0xFFFF8A50),
          dishEmoji: '🍝',
          culinaryBadge: 'CREAMY & GARLIC',
          icon: Icons.dinner_dining,
          imageUrl: 'https://images.unsplash.com/photo-1621996346565-e3d5d6281691?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_002':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF4F3810), Color(0xFF292014), Color(0xFF15151C)],
          accentColor: Color(0xFFF5A623),
          dishEmoji: '🧀',
          culinaryBadge: 'ROMAN CLASSIC',
          icon: Icons.restaurant,
          imageUrl: 'https://images.unsplash.com/photo-1612874742237-6526221588e3?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_003':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF521E14), Color(0xFF2B1615), Color(0xFF15151C)],
          accentColor: Color(0xFFE84A27),
          dishEmoji: '🍗',
          culinaryBadge: 'DOUBLE CRUNCH',
          icon: Icons.local_fire_department,
          imageUrl: 'https://images.unsplash.com/photo-1626082927389-6cd097cdc6ec?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_004':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF1E3F29), Color(0xFF172620), Color(0xFF15151C)],
          accentColor: Color(0xFF2ECC71),
          dishEmoji: '🌯',
          culinaryBadge: 'MEAL PREP HERO',
          icon: Icons.rice_bowl,
          imageUrl: 'https://images.unsplash.com/photo-1543339308-43e59d6b73a6?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_005':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF541B1B), Color(0xFF2E1719), Color(0xFF15151C)],
          accentColor: Color(0xFFFF5E4D),
          dishEmoji: '🍳',
          culinaryBadge: 'ONE-PAN SHAKSHUKA',
          icon: Icons.egg_alt,
          imageUrl: 'https://images.unsplash.com/photo-1590412200988-a436970781fa?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_006':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF3E1F14), Color(0xFF231618), Color(0xFF15151C)],
          accentColor: Color(0xFFFF9F43),
          dishEmoji: '🥢',
          culinaryBadge: '15-MIN ASIAN BOWL',
          icon: Icons.ramen_dining,
          imageUrl: 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_007':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF472A14), Color(0xFF261B16), Color(0xFF15151C)],
          accentColor: Color(0xFFF39C12),
          dishEmoji: '🥔',
          culinaryBadge: 'CRISPY SKILLET HASH',
          icon: Icons.soup_kitchen,
          imageUrl: 'https://images.unsplash.com/photo-1525351484163-7529414344d8?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_008':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF1B3B48), Color(0xFF17242E), Color(0xFF15151C)],
          accentColor: Color(0xFF48DBFB),
          dishEmoji: '🍋',
          culinaryBadge: 'PANTRY 15-MINUTE',
          icon: Icons.set_meal,
          imageUrl: 'https://images.unsplash.com/photo-1551183053-bf91a1d81141?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_009':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF561818), Color(0xFF2B1418), Color(0xFF15151C)],
          accentColor: Color(0xFFFF5252),
          dishEmoji: '🌶️',
          culinaryBadge: 'CRISPY PANKO TEXTURE',
          icon: Icons.whatshot,
          imageUrl: 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_010':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF4A1F12), Color(0xFF281715), Color(0xFF15151C)],
          accentColor: Color(0xFFFF793F),
          dishEmoji: '🍔',
          culinaryBadge: 'MAILLARD SMASH CRUST',
          icon: Icons.lunch_dining,
          imageUrl: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_011':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF4E1D1D), Color(0xFF2B1618), Color(0xFF15151C)],
          accentColor: Color(0xFFFF5252),
          dishEmoji: '🌿',
          culinaryBadge: 'STREET FOOD CLASSIC',
          icon: Icons.local_fire_department,
          imageUrl: 'https://images.unsplash.com/photo-1562967914-608f82629710?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_012':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF382F22), Color(0xFF201B14), Color(0xFF15151C)],
          accentColor: Color(0xFFE5B567),
          dishEmoji: '🍄',
          culinaryBadge: 'ALL\'ONDA TEXTURE',
          icon: Icons.rice_bowl,
          imageUrl: 'https://images.unsplash.com/photo-1633964913295-ceb43826e7c9?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_013':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF1D3B47), Color(0xFF15222E), Color(0xFF15151C)],
          accentColor: Color(0xFFFF8552),
          dishEmoji: '🐟',
          culinaryBadge: 'CRISPY SKIN CRACKLING',
          icon: Icons.set_meal,
          imageUrl: 'https://images.unsplash.com/photo-1467003909585-2f8a72700288?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_014':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF4B3914), Color(0xFF282012), Color(0xFF15151C)],
          accentColor: Color(0xFFF39C12),
          dishEmoji: '🥥',
          culinaryBadge: 'GOLDEN COCONUT',
          icon: Icons.soup_kitchen,
          imageUrl: 'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_015':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF3B1E14), Color(0xFF231614), Color(0xFF15151C)],
          accentColor: Color(0xFFFF793F),
          dishEmoji: '🥩',
          culinaryBadge: 'SESAME BULGOGI',
          icon: Icons.dinner_dining,
          imageUrl: 'https://images.unsplash.com/photo-1590301157890-4810ed352733?auto=format&fit=crop&w=680&q=75',
        );
      case 'mob_classic_016':
        return const RecipeVisualSpec(
          gradientColors: [Color(0xFF542410), Color(0xFF2D1610), Color(0xFF15151C)],
          accentColor: Color(0xFFFF7043),
          dishEmoji: '🍛',
          culinaryBadge: 'SILKY MAKHANI',
          icon: Icons.soup_kitchen,
          imageUrl: 'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?auto=format&fit=crop&w=680&q=75',
        );
    }

    if (!recipe.isBuiltIn) {
      return _forCustomOrImportedRecipe(recipe);
    }

    return switch (recipe.category) {
      RecipeCategory.onePot => const RecipeVisualSpec(
          gradientColors: [Color(0xFF482315), Color(0xFF1E1A24)],
          accentColor: Color(0xFFE84A27),
          dishEmoji: '🥘',
          culinaryBadge: 'ONE-PAN',
          icon: Icons.soup_kitchen,
          imageUrl: 'https://images.unsplash.com/photo-1590412200988-a436970781fa?auto=format&fit=crop&w=680&q=75',
        ),
      RecipeCategory.pasta => const RecipeVisualSpec(
          gradientColors: [Color(0xFF4D3412), Color(0xFF1E1A24)],
          accentColor: Color(0xFFF5A623),
          dishEmoji: '🍝',
          culinaryBadge: 'ITALIAN PASTA',
          icon: Icons.dinner_dining,
          imageUrl: 'https://images.unsplash.com/photo-1612874742237-6526221588e3?auto=format&fit=crop&w=680&q=75',
        ),
      RecipeCategory.crispyChicken => const RecipeVisualSpec(
          gradientColors: [Color(0xFF521E14), Color(0xFF1E1A24)],
          accentColor: Color(0xFFFF6F43),
          dishEmoji: '🍗',
          culinaryBadge: 'CRISPY CHICKEN',
          icon: Icons.local_fire_department,
          imageUrl: 'https://images.unsplash.com/photo-1626082927389-6cd097cdc6ec?auto=format&fit=crop&w=680&q=75',
        ),
      RecipeCategory.bowl => const RecipeVisualSpec(
          gradientColors: [Color(0xFF1E3F29), Color(0xFF1A2026)],
          accentColor: Color(0xFF2ECC71),
          dishEmoji: '🥣',
          culinaryBadge: 'POWER BOWL',
          icon: Icons.rice_bowl,
          imageUrl: 'https://images.unsplash.com/photo-1543339308-43e59d6b73a6?auto=format&fit=crop&w=680&q=75',
        ),
      RecipeCategory.highProtein => const RecipeVisualSpec(
          gradientColors: [Color(0xFF1D3E2A), Color(0xFF1A2026)],
          accentColor: Color(0xFF27AE60),
          dishEmoji: '💪',
          culinaryBadge: 'HIGH PROTEIN',
          icon: Icons.fitness_center,
          imageUrl: 'https://images.unsplash.com/photo-1467003909585-2f8a72700288?auto=format&fit=crop&w=680&q=75',
        ),
      RecipeCategory.quickDinner => const RecipeVisualSpec(
          gradientColors: [Color(0xFF3D2214), Color(0xFF1A1C24)],
          accentColor: Color(0xFFF5A623),
          dishEmoji: '⚡',
          culinaryBadge: 'QUICK DINNER',
          icon: Icons.bolt,
          imageUrl: 'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=680&q=75',
        ),
      RecipeCategory.budget => const RecipeVisualSpec(
          gradientColors: [Color(0xFF1F3833), Color(0xFF181C24)],
          accentColor: Color(0xFF2ECC71),
          dishEmoji: '🪙',
          culinaryBadge: 'BUDGET FRIENDLY',
          icon: Icons.savings_outlined,
          imageUrl: 'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=680&q=75',
        ),
    };
  }

  static const List<_DishVisualTheme> _dishThemes = [
    _DishVisualTheme(
      keywords: [
        'pasta',
        'spaghetti',
        'penne',
        'rigatoni',
        'fettuccine',
        'carbonara',
        'alfredo',
        'lasagna',
        'macaroni',
        'noodle',
        'ramen',
        'udon',
        'pad thai',
        'gnocchi',
        'bolognese',
      ],
      emoji: '🍝',
      icon: Icons.dinner_dining,
      imageUrls: [
        'https://images.unsplash.com/photo-1621996346565-e3d5d6281691?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1612874742237-6526221588e3?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1551183053-bf91a1d81141?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=680&q=75',
      ],
    ),
    _DishVisualTheme(
      keywords: [
        'burger',
        'cheeseburger',
        'smash',
        'sandwich',
        'panini',
        'wrap',
        'taco',
        'burrito',
        'quesadilla',
        'shawarma',
        'kebab',
        'pita',
        'slider',
      ],
      emoji: '🍔',
      icon: Icons.lunch_dining,
      imageUrls: [
        'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1562967914-608f82629710?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1543339308-43e59d6b73a6?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1550547660-d9450f859349?auto=format&fit=crop&w=680&q=75',
      ],
    ),
    _DishVisualTheme(
      keywords: [
        'pizza',
        'flatbread',
        'focaccia',
        'calzone',
        'margherita',
        'pepperoni',
      ],
      emoji: '🍕',
      icon: Icons.local_pizza_outlined,
      imageUrls: [
        'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?auto=format&fit=crop&w=680&q=75',
      ],
    ),
    _DishVisualTheme(
      keywords: [
        'chicken',
        'poultry',
        'wings',
        'drumstick',
        'tender',
        'nugget',
        'schnitzel',
        'katsu',
        'turkey',
        'duck',
      ],
      emoji: '🍗',
      icon: Icons.local_fire_department,
      imageUrls: [
        'https://images.unsplash.com/photo-1626082927389-6cd097cdc6ec?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1598103442097-8b74394b95c6?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1562967914-608f82629710?auto=format&fit=crop&w=680&q=75',
      ],
    ),
    _DishVisualTheme(
      keywords: [
        'salmon',
        'fish',
        'tuna',
        'shrimp',
        'prawn',
        'cod',
        'seabass',
        'sea bass',
        'trout',
        'crab',
        'lobster',
        'calamari',
        'sushi',
        'seafood',
      ],
      emoji: '🐟',
      icon: Icons.set_meal,
      imageUrls: [
        'https://images.unsplash.com/photo-1467003909585-2f8a72700288?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1519708227418-c8fd9a32b7a2?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1534422298391-e4f8c172dddb?auto=format&fit=crop&w=680&q=75',
      ],
    ),
    _DishVisualTheme(
      keywords: [
        'steak',
        'beef',
        'ribeye',
        'sirloin',
        'brisket',
        'meatball',
        'kofte',
        'lamb',
        'pork',
        'ribs',
        'bulgogi',
        'roast',
      ],
      emoji: '🥩',
      icon: Icons.restaurant,
      imageUrls: [
        'https://images.unsplash.com/photo-1590301157890-4810ed352733?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1558030006-450675393462?auto=format&fit=crop&w=680&q=75',
      ],
    ),
    _DishVisualTheme(
      keywords: [
        'soup',
        'stew',
        'curry',
        'chili',
        'broth',
        'chowder',
        'bisque',
        'masala',
        'tikka',
        'dal',
        'lentil',
        'shakshuka',
      ],
      emoji: '🍲',
      icon: Icons.soup_kitchen,
      imageUrls: [
        'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1590412200988-a436970781fa?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=680&q=75',
      ],
    ),
    _DishVisualTheme(
      keywords: [
        'risotto',
        'rice',
        'pilaf',
        'biryani',
        'paella',
        'bowl',
        'poke',
        'quinoa',
      ],
      emoji: '🍚',
      icon: Icons.rice_bowl,
      imageUrls: [
        'https://images.unsplash.com/photo-1633964913295-ceb43826e7c9?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1543339308-43e59d6b73a6?auto=format&fit=crop&w=680&q=75',
      ],
    ),
    _DishVisualTheme(
      keywords: [
        'egg',
        'omelette',
        'frittata',
        'pancake',
        'waffle',
        'toast',
        'breakfast',
        'brunch',
        'hash',
      ],
      emoji: '🍳',
      icon: Icons.egg_alt,
      imageUrls: [
        'https://images.unsplash.com/photo-1525351484163-7529414344d8?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1590412200988-a436970781fa?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1567620905732-2d1ec7ab7445?auto=format&fit=crop&w=680&q=75',
      ],
    ),
    _DishVisualTheme(
      keywords: [
        'salad',
        'greens',
        'kale',
        'caesar',
        'avocado',
        'tofu',
        'chickpea',
        'falafel',
        'hummus',
        'vegan',
        'vegetarian',
      ],
      emoji: '🥗',
      icon: Icons.eco_outlined,
      imageUrls: [
        'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=680&q=75',
      ],
    ),
    _DishVisualTheme(
      keywords: [
        'cake',
        'brownie',
        'cookie',
        'chocolate',
        'dessert',
        'tiramisu',
        'cheesecake',
        'muffin',
        'pastry',
        'ice cream',
        'pudding',
        'sweet',
        'tart',
      ],
      emoji: '🍰',
      icon: Icons.cake_outlined,
      imageUrls: [
        'https://images.unsplash.com/photo-1563729784474-d77dbb933a9e?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1551024506-0bccd828d307?auto=format&fit=crop&w=680&q=75',
        'https://images.unsplash.com/photo-1578985545062-69928b1d9587?auto=format&fit=crop&w=680&q=75',
      ],
    ),
  ];

  static final Map<RecipeCategory, List<String>> _categoryImagePools = {
    RecipeCategory.onePot: const [
      'https://images.unsplash.com/photo-1590412200988-a436970781fa?auto=format&fit=crop&w=680&q=75',
      'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=680&q=75',
      'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?auto=format&fit=crop&w=680&q=75',
    ],
    RecipeCategory.pasta: const [
      'https://images.unsplash.com/photo-1621996346565-e3d5d6281691?auto=format&fit=crop&w=680&q=75',
      'https://images.unsplash.com/photo-1612874742237-6526221588e3?auto=format&fit=crop&w=680&q=75',
      'https://images.unsplash.com/photo-1551183053-bf91a1d81141?auto=format&fit=crop&w=680&q=75',
    ],
    RecipeCategory.crispyChicken: const [
      'https://images.unsplash.com/photo-1626082927389-6cd097cdc6ec?auto=format&fit=crop&w=680&q=75',
      'https://images.unsplash.com/photo-1598103442097-8b74394b95c6?auto=format&fit=crop&w=680&q=75',
      'https://images.unsplash.com/photo-1562967914-608f82629710?auto=format&fit=crop&w=680&q=75',
    ],
    RecipeCategory.bowl: const [
      'https://images.unsplash.com/photo-1543339308-43e59d6b73a6?auto=format&fit=crop&w=680&q=75',
      'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?auto=format&fit=crop&w=680&q=75',
      'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=680&q=75',
    ],
    RecipeCategory.highProtein: const [
      'https://images.unsplash.com/photo-1467003909585-2f8a72700288?auto=format&fit=crop&w=680&q=75',
      'https://images.unsplash.com/photo-1544025162-d76694265947?auto=format&fit=crop&w=680&q=75',
      'https://images.unsplash.com/photo-1590301157890-4810ed352733?auto=format&fit=crop&w=680&q=75',
    ],
    RecipeCategory.quickDinner: const [
      'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=680&q=75',
      'https://images.unsplash.com/photo-1525351484163-7529414344d8?auto=format&fit=crop&w=680&q=75',
      'https://images.unsplash.com/photo-1556910103-1c02745aae4d?auto=format&fit=crop&w=680&q=75',
    ],
    RecipeCategory.budget: const [
      'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=680&q=75',
      'https://images.unsplash.com/photo-1633964913295-ceb43826e7c9?auto=format&fit=crop&w=680&q=75',
      'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=680&q=75',
    ],
  };

  static RecipeVisualSpec _forCustomOrImportedRecipe(Recipe recipe) {
    final seed = '${recipe.id}_${recipe.title}'.hashCode.abs();
    final titleLower = recipe.title.toLowerCase();
    final fullText = [
      titleLower,
      recipe.subtitle.toLowerCase(),
      recipe.tags.join(' ').toLowerCase(),
      recipe.ingredients.map((i) => i.name.toLowerCase()).join(' '),
    ].join(' ');

    _DishVisualTheme? bestTheme;
    var bestScore = 0;

    for (final theme in _dishThemes) {
      var score = 0;
      for (final kw in theme.keywords) {
        if (titleLower.contains(kw)) {
          score += 3; // Title matches weigh more than ingredient matches
        } else if (fullText.contains(kw)) {
          score += 1;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        bestTheme = theme;
      }
    }

    final categoryPool = _categoryImagePools[recipe.category] ??
        const ['https://images.unsplash.com/photo-1556910103-1c02745aae4d?auto=format&fit=crop&w=680&q=75'];
    final imageUrl = bestTheme != null
        ? bestTheme.imageUrls[seed % bestTheme.imageUrls.length]
        : categoryPool[seed % categoryPool.length];

    if (recipe.id.startsWith('social_')) {
      return RecipeVisualSpec(
        gradientColors: const [Color(0xFF1B3A4B), Color(0xFF1D2238), Color(0xFF14141C)],
        accentColor: const Color(0xFF00D2D3),
        dishEmoji: bestTheme?.emoji ?? '📲',
        culinaryBadge: 'SOCIAL MEDIA IMPORT',
        icon: bestTheme?.icon ?? Icons.bolt_rounded,
        imageUrl: imageUrl,
      );
    }
    if (recipe.id.startsWith('ai_') || recipe.sourceRecipeId != null) {
      return RecipeVisualSpec(
        gradientColors: const [Color(0xFF3E1E3D), Color(0xFF23182E), Color(0xFF14141C)],
        accentColor: const Color(0xFFFF6F43),
        dishEmoji: bestTheme?.emoji ?? '✨',
        culinaryBadge: 'AI CHEF CREATION',
        icon: bestTheme?.icon ?? Icons.auto_awesome,
        imageUrl: imageUrl,
      );
    }
    return RecipeVisualSpec(
      gradientColors: const [Color(0xFF422816), Color(0xFF241814), Color(0xFF14141C)],
      accentColor: const Color(0xFFF5A623),
      dishEmoji: bestTheme?.emoji ?? '👨‍🍳',
      culinaryBadge: 'MY SIGNATURE',
      icon: bestTheme?.icon ?? Icons.soup_kitchen,
      imageUrl: imageUrl,
    );
  }

  /// Returns allergen or disliked ingredient warnings matching the user profile.
  static List<String> findAllergenOrDislikeWarnings(
    Recipe recipe,
    PersonalTasteProfile profile,
  ) {
    final warnings = <String>[];
    final ingText = recipe.ingredients.map((i) => i.name.toLowerCase()).join(' ');

    for (final allergy in profile.allergies) {
      final token = allergy.trim().toLowerCase();
      if (token.isNotEmpty && ingText.contains(token)) {
        warnings.add('Allergen Warning: $allergy');
      }
    }
    for (final disliked in profile.dislikedIngredients) {
      final token = disliked.trim().toLowerCase();
      if (token.isNotEmpty && ingText.contains(token)) {
        warnings.add('Disliked Ingredient: $disliked');
      }
    }
    return warnings;
  }
}

class _DishVisualTheme {
  const _DishVisualTheme({
    required this.keywords,
    required this.emoji,
    required this.icon,
    required this.imageUrls,
  });

  final List<String> keywords;
  final String emoji;
  final IconData icon;
  final List<String> imageUrls;
}
