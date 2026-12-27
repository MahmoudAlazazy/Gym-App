import '../../l10n/generated/app_localizations.dart';

/// The kind of food a catalogue row is, worked out from its name.
///
/// The catalogue carries calories and macros, not a category, so the shelf the
/// coach filters by is read from the name with the words that name a food. Each
/// row lands on exactly one shelf, in the order below, and a row that names
/// nothing recognisable lands in "Other" rather than being guessed at.
class FoodCategory {
  const FoodCategory({
    required this.id,
    required this.label,
    required this.keywords,
    required this.seed,
  });

  /// Stable key for the shelf; [label] is what the coach reads.
  final String id;
  final String Function(AppLocalizations l) label;

  /// The words that put a row on this shelf, matched as whole words so
  /// "broiler" is not an oil and "graham" is not a ham.
  final List<String> keywords;

  /// What the search asks the server for when this shelf is picked and the
  /// coach has typed nothing: a shelf with nothing to search for would only
  /// filter the few rows already on screen.
  final String seed;

  static final List<FoodCategory> shelves = [
    FoodCategory(id: 'chicken', label: (l) => l.foodCatChicken, seed: 'chicken', keywords: ['chicken', 'turkey', 'duck', 'hen', 'quail']),
    FoodCategory(id: 'meat', label: (l) => l.foodCatMeat, seed: 'beef', keywords: ['beef', 'pork', 'lamb', 'veal', 'bacon', 'ham', 'sausage', 'steak', 'venison', 'goat', 'meat', 'pepperoni', 'salami']),
    FoodCategory(id: 'fish', label: (l) => l.foodCatFish, seed: 'fish', keywords: ['fish', 'salmon', 'tuna', 'shrimp', 'prawn', 'crab', 'lobster', 'cod', 'sardine', 'mackerel', 'oyster', 'clam', 'mussel', 'seafood', 'tilapia', 'anchovy', 'herring', 'trout', 'catfish', 'pollock', 'bass', 'snapper']),
    FoodCategory(id: 'eggs', label: (l) => l.foodCatEggs, seed: 'egg', keywords: ['egg', 'eggs']),
    FoodCategory(id: 'dairy', label: (l) => l.foodCatDairy, seed: 'milk', keywords: ['milk', 'cheese', 'yogurt', 'yoghurt', 'cream', 'butter', 'kefir', 'whey', 'casein', 'dairy']),
    FoodCategory(id: 'grains', label: (l) => l.foodCatGrains, seed: 'rice', keywords: ['rice', 'bread', 'pasta', 'oats', 'oat', 'wheat', 'flour', 'cereal', 'noodle', 'noodles', 'quinoa', 'barley', 'cornmeal', 'tortilla', 'bun', 'bagel', 'couscous', 'cracker', 'crackers', 'muffin', 'biscuit', 'pita', 'rye', 'millet', 'buckwheat', 'granola', 'macaroni', 'spaghetti']),
    FoodCategory(id: 'vegetables', label: (l) => l.foodCatVegetables, seed: 'tomato', keywords: ['tomato', 'tomatoes', 'potato', 'potatoes', 'onion', 'onions', 'carrot', 'carrots', 'lettuce', 'spinach', 'broccoli', 'pepper', 'peppers', 'cucumber', 'cabbage', 'mushroom', 'mushrooms', 'garlic', 'zucchini', 'eggplant', 'corn', 'celery', 'beet', 'beets', 'pumpkin', 'squash', 'cauliflower', 'asparagus', 'kale', 'vegetable', 'vegetables', 'salad', 'radish', 'radishes', 'turnip', 'leek', 'leeks', 'okra', 'artichoke', 'chard', 'sprout', 'sprouts', 'olive', 'olives', 'bamboo']),
    FoodCategory(id: 'fruits', label: (l) => l.foodCatFruits, seed: 'apple', keywords: ['apple', 'apples', 'banana', 'bananas', 'orange', 'oranges', 'berry', 'berries', 'grape', 'grapes', 'mango', 'mangoes', 'peach', 'peaches', 'pear', 'pears', 'pineapple', 'melon', 'watermelon', 'lemon', 'lemons', 'lime', 'limes', 'plum', 'plums', 'cherry', 'cherries', 'apricot', 'apricots', 'fig', 'figs', 'date', 'dates', 'avocado', 'avocados', 'fruit', 'fruits', 'papaya', 'kiwi', 'guava', 'pomegranate', 'raisin', 'raisins', 'prune', 'prunes', 'tangerine', 'grapefruit', 'nectarine', 'persimmon', 'cranberry', 'cranberries']),
    FoodCategory(id: 'legumes', label: (l) => l.foodCatLegumes, seed: 'lentil', keywords: ['lentil', 'lentils', 'bean', 'beans', 'chickpea', 'chickpeas', 'pea', 'peas', 'soy', 'soya', 'soybean', 'tofu', 'hummus', 'falafel', 'lupin', 'mung', 'azuki', 'pulse', 'pulses', 'edamame', 'tempeh', 'عدس', 'فول', 'حمص', 'لوبيا', 'فاصوليا', 'بازلاء', 'بسلة', 'صويا', 'توفو', 'ترمس', 'ماش', 'بقوليات', 'طعمية', 'فلافل']),
    FoodCategory(id: 'nuts', label: (l) => l.foodCatNuts, seed: 'almond', keywords: ['nut', 'nuts', 'almond', 'almonds', 'walnut', 'walnuts', 'cashew', 'cashews', 'pistachio', 'pistachios', 'peanut', 'peanuts', 'pecan', 'pecans', 'hazelnut', 'hazelnuts', 'seed', 'seeds', 'sesame', 'sunflower', 'flax', 'chia']),
    FoodCategory(id: 'drinks', label: (l) => l.foodCatDrinks, seed: 'juice', keywords: ['juice', 'coffee', 'tea', 'soda', 'beer', 'wine', 'water', 'drink', 'drinks', 'beverage', 'cola', 'lemonade', 'smoothie', 'cider', 'liquor', 'whiskey', 'vodka', 'rum', 'cocktail', 'nectar']),
    FoodCategory(id: 'sweets', label: (l) => l.foodCatSweets, seed: 'cake', keywords: ['sugar', 'cake', 'cakes', 'cookie', 'cookies', 'chocolate', 'candy', 'candies', 'pie', 'pies', 'dessert', 'desserts', 'honey', 'syrup', 'jam', 'jams', 'ice cream', 'frosting', 'pudding', 'sweet', 'sweets', 'marshmallow', 'caramel', 'gelatin']),
    FoodCategory(id: 'fats', label: (l) => l.foodCatFats, seed: 'oil', keywords: ['oil', 'margarine', 'lard', 'shortening', 'mayonnaise', 'dressing', 'tallow']),
    FoodCategory(id: 'other', label: (l) => l.foodCatOther, seed: '', keywords: []),
  ];

  /// The shelf a name belongs to. "Other" catches what the shelves above it did
  /// not; it is never a wildcard.
  ///
  /// The name is read in either language: English as whole words, so "broiler"
  /// is not oil and "graham" is not a ham, and Arabic as a substring, because
  /// the article and the plural ride on the word. [nameAr] is the row's own
  /// Arabic name, when the catalogue has one.
  static String shelfOf(String name, {String? nameAr}) {
    final lower = name.toLowerCase();
    final words = RegExp(r'[a-z]+').allMatches(lower).map((m) => m.group(0)!).toSet();
    final arabic = (nameAr ?? '').trim();
    for (final category in shelves) {
      for (final keyword in category.keywords) {
        final bool hit;
        if (_isArabic(keyword)) {
          hit = arabic.isNotEmpty && arabic.contains(keyword);
        } else if (keyword.contains(' ')) {
          hit = lower.contains(keyword);
        } else {
          hit = words.contains(keyword);
        }
        if (hit) return category.id;
      }
    }
    return 'other';
  }

  static bool _isArabic(String word) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(word);

  static FoodCategory byId(String id) => shelves.firstWhere((c) => c.id == id, orElse: () => shelves.last);
}
