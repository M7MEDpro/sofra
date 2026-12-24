import 'models.dart';

/// The built-in dishes. Mirrors `supabase/seed.sql`.
const cookbook = [
  Dish(
    id: 'molokhia',
    name: 'Molokhia',
    blurb: 'Jute leaves in broth, finished with fried garlic and coriander.',
    tint: 0xFF5E8A5A,
    steps: [
      CookStep('Chop the molokhia fine', 10, hands: true),
      CookStep('Bring the broth to a simmer', 15, fire: true),
      CookStep(
        "Stir in the leaves, don't let it boil",
        6,
        hands: true,
        fire: true,
      ),
      CookStep(
        'Fry garlic and coriander, tip it in',
        4,
        hands: true,
        fire: true,
      ),
    ],
    ingredients: [
      Ingredient('Molokhia leaves', 70, 'g'),
      Ingredient('Chicken broth', 250, 'ml'),
      Ingredient('Garlic', 1.5, 'cloves'),
      Ingredient('Ground coriander', 0.5, 'tsp'),
      Ingredient('Ghee', 8, 'g'),
    ],
  ),
  Dish(
    id: 'rice',
    name: 'Rice',
    blurb: 'Short grain with vermicelli toasted in ghee.',
    tint: 0xFFCDB78A,
    steps: [
      CookStep('Rinse the rice until it runs clear', 4, hands: true),
      CookStep('Toast the vermicelli in ghee', 5, hands: true, fire: true),
      CookStep('Cover the rice and leave it alone', 18, fire: true),
      CookStep('Off the heat, lid on', 8),
    ],
    ingredients: [
      Ingredient('Egyptian rice', 75, 'g'),
      Ingredient('Vermicelli', 12, 'g'),
      Ingredient('Ghee', 8, 'g'),
      Ingredient('Water', 110, 'ml'),
    ],
  ),
  Dish(
    id: 'bamia',
    name: 'Bamia',
    blurb: 'Okra simmered in tomato until it gives.',
    tint: 0xFFC0654A,
    steps: [
      CookStep('Trim the okra', 8, hands: true),
      CookStep('Soften the onion and garlic', 6, hands: true, fire: true),
      CookStep('Simmer the okra in tomato', 38, fire: true),
    ],
    ingredients: [
      Ingredient('Small okra', 100, 'g'),
      Ingredient('Tomato, grated', 120, 'g'),
      Ingredient('Onion', 0.25, ''),
      Ingredient('Garlic', 0.75, 'cloves'),
      Ingredient('Lemon', 0.25, ''),
    ],
  ),
  Dish(
    id: 'salad',
    name: 'Baladi salad',
    blurb: 'Everything diced small, dressed at the last minute.',
    tint: 0xFF8FA861,
    steps: [
      CookStep('Dice everything small', 11, hands: true),
      CookStep('Dress it with lemon and cumin', 2, hands: true),
    ],
    ingredients: [
      Ingredient('Tomatoes', 0.75, ''),
      Ingredient('Cucumbers', 0.5, ''),
      Ingredient('Red onion', 0.25, ''),
      Ingredient('Parsley', 5, 'g'),
      Ingredient('Lemon', 0.25, ''),
    ],
  ),
  Dish(
    id: 'kofta',
    name: 'Kofta',
    blurb: 'Grilled beef fingers under tahini.',
    tint: 0xFF96694C,
    steps: [
      CookStep('Mix and shape the kofta', 14, hands: true),
      CookStep('Grill, turning once', 13, fire: true),
      CookStep('Rest, then spoon over tahini', 4, hands: true),
    ],
    ingredients: [
      Ingredient('Minced beef', 125, 'g'),
      Ingredient('Onion', 0.25, ''),
      Ingredient('Parsley', 5, 'g'),
      Ingredient('Tahini', 20, 'g'),
    ],
  ),
  Dish(
    id: 'shakshuka',
    name: 'Shakshuka',
    blurb: 'Eggs set in peppers and tomato.',
    tint: 0xFFCB6A3F,
    steps: [
      CookStep('Slice the peppers and onion', 6, hands: true),
      CookStep('Cook the sauce down', 14, fire: true),
      CookStep('Crack in the eggs and cover', 6, hands: true, fire: true),
    ],
    ingredients: [
      Ingredient('Eggs', 1, ''),
      Ingredient('Tomato, chopped', 130, 'g'),
      Ingredient('Green peppers', 0.5, ''),
      Ingredient('Cumin', 0.25, 'tsp'),
    ],
  ),
  Dish(
    id: 'lentil',
    name: 'Lentil soup',
    blurb: 'Smooth, yellow, with lemon squeezed at the table.',
    tint: 0xFFD9A441,
    steps: [
      CookStep('Chop the onion and carrot', 5, hands: true),
      CookStep('Simmer the lentils until soft', 28, fire: true),
      CookStep('Blend until smooth', 4, hands: true, fire: true),
    ],
    ingredients: [
      Ingredient('Red lentils', 60, 'g'),
      Ingredient('Water', 300, 'ml'),
      Ingredient('Carrot', 0.25, ''),
      Ingredient('Cumin', 0.25, 'tsp'),
      Ingredient('Lemon', 0.25, ''),
    ],
  ),
];

Dish dishById(String id) => cookbook.firstWhere((d) => d.id == id);
