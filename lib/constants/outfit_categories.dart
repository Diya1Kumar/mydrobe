const List<String> kDefaultTopKeywords = [
  'top',
  'tshirt',
  'tee',
  'shirt',
  'hoodie',
  'kurta',
  'jacket',
  'coat',
  'sweater',
  'cardigan',
  'blouse',
  'crewneck',
  'sweatshirt',
  'henley',
];

const List<String> kDefaultBottomKeywords = [
  'jean',
  'trouser',
  'skirt',
  'pant',
  'short',
  'jogger',
  'legging',
  'culotte',
  'chino',
  'cargo',
  'dress',
];

const Map<String, Map<String, List<String>>> kOutfitCategoryMap = {
  "Casual": {
    "tops": ["top", "tops", "tshirt", "tshirts"],
    "bottoms": ["jeans"],
  },
  "Traditional": {
    "tops": ["kurta"],
    "bottoms": ["jeans"],
  },
  "Party": {
    "tops": ["top", "tops", "blouse"],
    "bottoms": ["skirt", "skirts"],
  },
  "Festive": {
    "tops": ["kurta"],
    "bottoms": ["jeans"],
  },
  "Work": {
    "tops": ["shirt", "shirts"],
    "bottoms": ["trouser", "trousers"],
  },
  "Travel": {
    "tops": ["top", "tops", "tshirt", "tshirts"],
    "bottoms": ["jeans"],
  },
  "Summer": {
    "tops": ["top", "tops", "tshirt", "tshirts"],
    "bottoms": ["skirt", "skirts"],
  },
  "Winter": {
    "tops": ["hoodie", "hoodies", "jacket", "jackets"],
    "bottoms": ["jeans"],
  },
};
