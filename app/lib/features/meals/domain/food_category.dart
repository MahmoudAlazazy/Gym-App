/// What kind of food a catalogue row is, worked out from its name.
///
/// The catalogue has no image and no category column (7,558 rows, name and
/// numbers only), so the picture beside a food is chosen by what the food is:
/// chicken reads as chicken, rice as rice. An unfamiliar name falls to [other]
/// rather than to a wrong picture.
enum FoodCategory {
  chicken,
  meat,
  fish,
  rice,
  pasta,
  bread,
  egg,
  dairy,
  fruit,
  vegetable,
  nuts,
  oil,
  sweets,
  drink,
  other,
}

const Map<FoodCategory, List<String>> _words = {
  FoodCategory.chicken: [
    'chicken', 'turkey', 'hen', 'poultry', 'دجاج', 'فراخ', 'ديك', 'تركي',
  ],
  FoodCategory.meat: [
    'beef', 'pork', 'lamb', 'mutton', 'veal', 'bacon', 'ham', 'sausage', 'steak',
    'meat', 'burger', 'salami', 'لحم', 'لحمة', 'بقري', 'ضاني', 'كبد', 'سجق', 'برجر',
  ],
  FoodCategory.fish: [
    'fish', 'salmon', 'tuna', 'shrimp', 'prawn', 'sardine', 'cod', 'tilapia',
    'seafood', 'mackerel', 'crab', 'lobster', 'سمك', 'سلمون', 'تونة', 'جمبري', 'روبيان', 'سردين',
  ],
  FoodCategory.rice: ['rice', 'risotto', 'أرز', 'رز', 'ارز'],
  FoodCategory.pasta: [
    'pasta', 'spaghetti', 'macaroni', 'noodle', 'penne', 'lasagna', 'couscous',
    'مكرونة', 'معكرونة', 'اسباجتي', 'نودلز',
  ],
  FoodCategory.bread: [
    'bread', 'toast', 'bagel', 'bun', 'baguette', 'pita', 'tortilla', 'cracker',
    'عيش', 'خبز', 'توست', 'فينو', 'بقسماط',
  ],
  FoodCategory.egg: ['egg', 'omelet', 'omelette', 'بيض', 'اومليت'],
  FoodCategory.dairy: [
    'milk', 'cheese', 'yogurt', 'yoghurt', 'cream', 'butter', 'labneh', 'kefir',
    'لبن', 'حليب', 'جبن', 'جبنة', 'زبادي', 'زبادى', 'قشطة', 'زبدة', 'لبنة',
  ],
  FoodCategory.fruit: [
    'apple', 'banana', 'orange', 'grape', 'berry', 'berries', 'mango', 'date',
    'fig', 'peach', 'pear', 'melon', 'watermelon', 'pineapple', 'lemon', 'kiwi',
    'strawberr', 'avocado', 'pomegranate', 'apricot', 'cherry', 'fruit',
    'تفاح', 'موز', 'برتقال', 'عنب', 'فراولة', 'مانجو', 'بلح', 'تمر', 'تين', 'خوخ',
    'كمثرى', 'بطيخ', 'شمام', 'أناناس', 'ليمون', 'كيوي', 'رمان', 'مشمش', 'فاكهة',
  ],
  FoodCategory.vegetable: [
    'tomato', 'potato', 'onion', 'garlic', 'carrot', 'cucumber', 'pepper', 'lettuce',
    'spinach', 'broccoli', 'cabbage', 'zucchini', 'eggplant', 'bean', 'lentil',
    'pea', 'corn', 'mushroom', 'celery', 'radish', 'vegetable', 'salad', 'herb',
    'parsley', 'mint', 'okra', 'molokhia', 'بامية',
    'طماطم', 'بطاطس', 'بصل', 'توم', 'جزر', 'خيار', 'فلفل', 'خس', 'سبانخ', 'بروكلي',
    'كرنب', 'كوسة', 'باذنجان', 'فاصوليا', 'عدس', 'بسلة', 'ذرة', 'مشروم', 'كرفس',
    'فجل', 'خضار', 'سلطة', 'بقدونس', 'نعناع', 'ملوخية',
  ],
  FoodCategory.nuts: [
    'nut', 'almond', 'walnut', 'cashew', 'pistachio', 'peanut', 'hazelnut', 'seed',
    'sesame', 'مكسرات', 'لوز', 'جوز', 'كاجو', 'فستق', 'فول سوداني', 'بندق', 'سمسم', 'بزر',
  ],
  FoodCategory.oil: ['oil', 'olive', 'ghee', 'margarine', 'زيت', 'زيتون', 'سمنة', 'سمن'],
  FoodCategory.sweets: [
    'sugar', 'honey', 'chocolate', 'cake', 'cookie', 'biscuit', 'candy', 'jam',
    'dessert', 'ice cream', 'syrup', 'nutella', 'سكر', 'عسل', 'شوكولاتة', 'كيك',
    'بسكوت', 'حلويات', 'مربى', 'مربي', 'ايس كريم', 'آيس كريم', 'حلاوة',
  ],
  FoodCategory.drink: [
    'juice', 'coffee', 'tea', 'cola', 'soda', 'water', 'drink', 'beverage', 'smoothie',
    'عصير', 'قهوة', 'شاي', 'كولا', 'مياه', 'مشروب',
  ],
};

/// The category of a food, from its name in either language.
FoodCategory categoryOf(String name, {String? nameAr}) {
  final haystack = '${name.toLowerCase()} ${(nameAr ?? '').toLowerCase()}';
  for (final entry in _words.entries) {
    for (final word in entry.value) {
      if (word.isEmpty) continue;
      if (haystack.contains(word)) return entry.key;
    }
  }
  return FoodCategory.other;
}
