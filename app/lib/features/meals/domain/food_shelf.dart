import '../../../l10n/generated/app_localizations.dart';

/// The shelf a catalogue row belongs to, read from its own name.
///
/// The catalogue carries a name and numbers, no category column, so the filter
/// the client picks with is read from the food's name in either language. A row
/// that names nothing recognisable belongs to no shelf: it stays on "all" and
/// is never guessed onto a shelf it is not.
///
/// [seed] is the word one page of that shelf is read with when the picker opens:
/// the catalogue is seven thousand rows and a page is a hundred, so asking for
/// each shelf's own word once is what makes every filter show food without the
/// client typing anything.
enum FoodShelf {
  chicken('chicken'),
  meat('beef'),
  fish('fish'),
  eggs('egg'),
  dairy('milk'),
  grains('rice'),
  vegetables('tomato'),
  fruits('apple'),
  nuts('almond'),
  legumes('lentil');

  const FoodShelf(this.seed);

  /// The word the shelf's first page is asked for with.
  final String seed;

  String label(AppLocalizations l) => switch (this) {
        FoodShelf.chicken => l.foodCatChicken,
        FoodShelf.meat => l.foodCatMeat,
        FoodShelf.fish => l.foodCatFish,
        FoodShelf.eggs => l.foodCatEggs,
        FoodShelf.dairy => l.foodCatDairy,
        FoodShelf.grains => l.foodCatGrains,
        FoodShelf.vegetables => l.foodCatVegetables,
        FoodShelf.fruits => l.foodCatFruits,
        FoodShelf.nuts => l.foodCatNuts,
        FoodShelf.legumes => l.foodCatLegumes,
      };

  /// The words that put a name on this shelf.
  List<String> get words => _words[this]!;

  /// The shelf a food belongs to, or null when its name names nothing on the
  /// list. English is matched as whole words, so "broiler" is not oil and
  /// "graham" is not a ham; Arabic is matched as a substring, because the
  /// article and the plural ride on the word.
  static FoodShelf? of(String name, {String? nameAr}) {
    final lower = name.toLowerCase();
    final words = RegExp(r'[a-z]+').allMatches(lower).map((m) => m.group(0)!).toSet();
    final arabic = (nameAr ?? '').trim();
    for (final shelf in values) {
      for (final word in shelf.words) {
        if (_isArabic(word)) {
          if (arabic.isNotEmpty && arabic.contains(word)) return shelf;
        } else if (word.contains(' ')) {
          if (lower.contains(word)) return shelf;
        } else if (words.contains(word)) {
          return shelf;
        }
      }
    }
    return null;
  }

  static bool _isArabic(String word) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(word);
}

const Map<FoodShelf, List<String>> _words = {
  FoodShelf.chicken: [
    'chicken', 'turkey', 'duck', 'hen', 'quail', 'poultry',
    'دجاج', 'فراخ', 'ديك', 'تركي', 'بط', 'سمان',
  ],
  FoodShelf.meat: [
    'beef', 'pork', 'lamb', 'veal', 'bacon', 'ham', 'sausage', 'steak',
    'venison', 'goat', 'meat', 'pepperoni', 'salami', 'mutton',
    'لحم', 'لحوم', 'بقري', 'ضاني', 'ضأن', 'خروف', 'كندوز', 'بتلو', 'سجق', 'بسطرمة',
  ],
  FoodShelf.fish: [
    'fish', 'salmon', 'tuna', 'shrimp', 'prawn', 'crab', 'lobster', 'cod',
    'sardine', 'mackerel', 'oyster', 'clam', 'mussel', 'seafood', 'tilapia',
    'anchovy', 'herring', 'trout', 'catfish', 'pollock', 'bass', 'snapper',
    'سمك', 'أسماك', 'تونة', 'سلمون', 'جمبري', 'روبيان', 'سردين', 'ماكريل', 'بلطي', 'بوري', 'كابوريا',
  ],
  FoodShelf.eggs: [
    'egg', 'eggs', 'omelet', 'omelette',
    'بيض', 'بيضة', 'أومليت',
  ],
  FoodShelf.dairy: [
    'milk', 'cheese', 'yogurt', 'yoghurt', 'cream', 'butter', 'kefir',
    'whey', 'casein', 'dairy', 'labneh',
    'لبن', 'حليب', 'جبن', 'جبنة', 'زبادي', 'زبدة', 'قشطة', 'كريمة', 'لبنة', 'رايب',
  ],
  FoodShelf.grains: [
    'rice', 'bread', 'pasta', 'oats', 'oat', 'wheat', 'flour', 'cereal',
    'noodle', 'noodles', 'quinoa', 'barley', 'cornmeal', 'tortilla', 'bun',
    'bagel', 'couscous', 'cracker', 'crackers', 'muffin', 'biscuit', 'pita',
    'rye', 'millet', 'buckwheat', 'granola', 'macaroni', 'spaghetti',
    'أرز', 'رز', 'خبز', 'عيش', 'مكرونة', 'معكرونة', 'شوفان', 'قمح', 'دقيق', 'برغل', 'كسكس', 'ذرة',
  ],
  FoodShelf.vegetables: [
    'tomato', 'tomatoes', 'potato', 'potatoes', 'onion', 'onions', 'carrot',
    'carrots', 'lettuce', 'spinach', 'broccoli', 'pepper', 'peppers',
    'cucumber', 'cabbage', 'mushroom', 'mushrooms', 'garlic', 'zucchini',
    'eggplant', 'corn', 'celery', 'beet', 'beets', 'pumpkin', 'squash',
    'cauliflower', 'asparagus', 'kale', 'vegetable', 'vegetables', 'salad',
    'radish', 'radishes', 'turnip', 'leek', 'leeks', 'okra', 'artichoke',
    'chard', 'sprout', 'sprouts', 'olive', 'olives', 'bamboo',
    'طماطم', 'بطاطس', 'بصل', 'جزر', 'خس', 'سبانخ', 'بروكلي', 'فلفل', 'خيار',
    'كرنب', 'ملفوف', 'مشروم', 'ثوم', 'كوسة', 'باذنجان', 'كرفس', 'بنجر', 'قرع',
    'قرنبيط', 'هليون', 'جرجير', 'فجل', 'لفت', 'كرات', 'بامية', 'خرشوف', 'زيتون', 'سلطة',
  ],
  FoodShelf.fruits: [
    'apple', 'apples', 'banana', 'bananas', 'orange', 'oranges', 'berry',
    'berries', 'grape', 'grapes', 'mango', 'mangoes', 'peach', 'peaches',
    'pear', 'pears', 'pineapple', 'melon', 'watermelon', 'lemon', 'lemons',
    'lime', 'limes', 'plum', 'plums', 'cherry', 'cherries', 'apricot',
    'apricots', 'fig', 'figs', 'date', 'dates', 'avocado', 'avocados',
    'fruit', 'fruits', 'papaya', 'kiwi', 'guava', 'pomegranate', 'raisin',
    'raisins', 'prune', 'prunes', 'tangerine', 'grapefruit', 'nectarine',
    'persimmon', 'cranberry', 'cranberries',
    'تفاح', 'موز', 'برتقال', 'عنب', 'فراولة', 'مانجو', 'خوخ', 'كمثرى', 'أناناس',
    'بطيخ', 'شمام', 'ليمون', 'برقوق', 'كرز', 'مشمش', 'تين', 'تمر', 'أفوكادو',
    'بابايا', 'كيوي', 'جوافة', 'رمان', 'زبيب', 'يوسفي', 'جريب فروت',
  ],
  FoodShelf.nuts: [
    'nut', 'nuts', 'almond', 'almonds', 'walnut', 'walnuts', 'cashew',
    'cashews', 'pistachio', 'pistachios', 'peanut', 'peanuts', 'pecan',
    'pecans', 'hazelnut', 'hazelnuts', 'seed', 'seeds', 'sesame', 'sunflower',
    'flax', 'chia',
    'مكسرات', 'لوز', 'جوز', 'كاجو', 'فستق', 'بندق', 'بذور', 'سمسم', 'عباد الشمس', 'كتان', 'شيا',
  ],
  FoodShelf.legumes: [
    'lentil', 'lentils', 'bean', 'beans', 'chickpea', 'chickpeas', 'pea',
    'peas', 'soy', 'soya', 'soybean', 'tofu', 'hummus', 'falafel', 'lupin',
    'mung', 'azuki', 'pulse', 'pulses', 'edamame', 'tempeh',
    'عدس', 'فول', 'حمص', 'لوبيا', 'فاصوليا', 'بازلاء', 'بسلة', 'صويا', 'توفو',
    'ترمس', 'ماش', 'بقوليات', 'طعمية', 'فلافل',
  ],
};
