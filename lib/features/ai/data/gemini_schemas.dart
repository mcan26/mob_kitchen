import 'package:google_generative_ai/google_generative_ai.dart';

import '../../../../core/domain/aisle_category.dart';
import '../../../../core/domain/measurement_unit.dart';
import '../../recipes/domain/entities/recipe_enums.dart';

/// Strict JSON Schema definitions for Gemini Structured Outputs.
class GeminiSchemas {
  const GeminiSchemas._();

  /// Schema for a single recipe ingredient.
  static final Schema ingredientSchema = Schema.object(
    description: 'Recipe ingredient with supermarket buying tip and substitute option',
    properties: {
      'name': Schema.string(
        description: 'Ingredient name in English (e.g. Boneless chicken thighs)',
      ),
      'amount': Schema.number(
        description: 'Numeric quantity (e.g. 300 or 1.5)',
      ),
      'unit': Schema.enumString(
        enumValues: MeasurementUnit.jsonValues,
        description: 'Measurement unit',
      ),
      'aisle_category': Schema.enumString(
        enumValues: AisleCategory.jsonValues,
        description: 'Supermarket aisle category',
      ),
      'preparation_note': Schema.string(
        description: 'Prep note (e.g. thinly sliced, room temperature)',
        nullable: true,
      ),
      'buying_tip': Schema.string(
        description: 'Chef tip on how to pick the best ingredient at the store',
        nullable: true,
      ),
      'substitute_option': Schema.string(
        description: 'Practical substitute if this ingredient is unavailable or expensive',
        nullable: true,
      ),
    },
    requiredProperties: ['name', 'amount', 'unit', 'aisle_category'],
  );

  /// Schema for a single cooking step.
  static final Schema stepSchema = Schema.object(
    description: 'Cooking step with sensory cues, chef tip, and optional timer',
    properties: {
      'step_number': Schema.integer(description: '1-based step index'),
      'title': Schema.string(
        description: 'Concise step title (e.g. Pat dry and sear the chicken)',
      ),
      'instruction': Schema.string(description: 'Detailed step-by-step instruction'),
      'sensory_cue': Schema.string(
        description: 'Visual, audio, or aroma cue indicating doneness',
      ),
      'chef_tip': Schema.string(
        description: 'Key culinary technique tip and why it works',
      ),
      'timer_seconds': Schema.integer(
        description: 'Countdown timer duration in seconds, or null if not needed',
        nullable: true,
      ),
      'mistake_warning': Schema.string(
        description: 'Common pitfall warning to avoid',
        nullable: true,
      ),
    },
    requiredProperties: [
      'step_number',
      'title',
      'instruction',
      'sensory_cue',
      'chef_tip',
    ],
  );

  /// Nutritional macros schema per serving.
  static final Schema macrosSchema = Schema.object(
    description: 'Estimated nutritional macros per serving',
    properties: {
      'kcal': Schema.integer(description: 'Calories per serving (kcal)'),
      'protein': Schema.integer(description: 'Protein in grams'),
      'carbs': Schema.integer(description: 'Carbohydrates in grams'),
      'fat': Schema.integer(description: 'Fat in grams'),
    },
    requiredProperties: ['kcal', 'protein', 'carbs', 'fat'],
  );

  /// Complete SimmerLink recipe output schema.
  static final Schema recipeSchema = Schema.object(
    description: 'Complete SimmerLink chef-tested recipe output in English',
    properties: {
      'title': Schema.string(description: 'Punchy, appetizing recipe title'),
      'subtitle': Schema.string(description: 'One-sentence hook summarizing the dish'),
      'category': Schema.enumString(
        enumValues: RecipeCategory.jsonValues,
        description: 'Recipe category',
      ),
      'prep_time': Schema.integer(description: 'Preparation time in minutes'),
      'cook_time': Schema.integer(description: 'Cooking time in minutes'),
      'base_servings': Schema.integer(description: 'Default number of servings'),
      'difficulty': Schema.enumString(
        enumValues: Difficulty.jsonValues,
        description: 'Difficulty level',
      ),
      'macros': macrosSchema,
      'tags': Schema.array(
        items: Schema.string(),
        description: 'Recipe tags (e.g. one-pan, high-protein, 20-minute)',
      ),
      'chef_golden_rules': Schema.array(
        items: Schema.string(),
        description: '2-3 golden culinary rules required for success',
      ),
      'storage_and_reheating_tip': Schema.string(
        description: 'Fridge/freezer storage and reheating tip to preserve texture',
      ),
      'ingredients': Schema.array(
        items: ingredientSchema,
        description: 'Complete ingredient list',
      ),
      'steps': Schema.array(
        items: stepSchema,
        description: 'Ordered cooking steps',
      ),
    },
    requiredProperties: [
      'title',
      'subtitle',
      'category',
      'prep_time',
      'cook_time',
      'base_servings',
      'difficulty',
      'macros',
      'tags',
      'chef_golden_rules',
      'storage_and_reheating_tip',
      'ingredients',
      'steps',
    ],
  );
}
