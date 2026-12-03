# Drift report

- **Baseline:** Version 27.2.1 (Build 26B131); `com.apple.fm.language.instruct_3b.fm_api_generic.draft?variant=generic_sparse_16.1000.81614.13.205144,0`, `com.apple.fm.language.instruct_3b.fm_api_generic_3b?variant=generic_sparse_16.1000.0.13.103404,0`, `com.apple.fm.language.instruct_3b.tokenizer?variant=generic_sparse_16.1000.0.13.205140,0`
- **Candidate:** Version 27.2.1 (Build 24B156); `com.apple.fm.language.instruct_3b.fm_api_generic.draft_14.1000.81620.13.205102,0`, `com.apple.fm.language.instruct_3b.fm_api_generic_14.1000.0.13.103387,0`, `com.apple.fm.language.instruct_3b.tokenizer_14.1000.0.13.205100,0`
- **Model assets:** different
- No pass criterion was given, so cases are only unchanged or changed.

**24 cases: 24 changed.**

| Result | Cases |
|---|---|
| Changed | 24 |

Output tokens over the compared cases: 2428 → 3568.
Time to answer over the compared cases: 103.2 s → 139.5 s (noisy: the first request of a run is much slower).

## Changed (24)

### `evaluation-ondevice`: Available muscle groups: 0=Chest, 1=Shoulders, 2=Triceps Which two groups should I train today, with…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Push Training","picks":[{"details":["Bench Press","Push-ups","Chest Fly"],"index":0,"name":"Chest"},{"details":["Lateral Raises","Front Raises","Overhead Press"],"index":1,"name":"Shoulders"}],"reason":"Chest and shoulders are both part of a push training day."}

After:

> {"label":"Push day: chest and shoulders","picks":[{"details":["Bench press","Push-ups","Chest fly"],"index":0,"name":"Chest"},{"details":["Shoulder press","Lateral raises","Front raises"],"index":1,"name":"Shoulders"}],"reason":"Both groups are part of the push training category."}

Output tokens: 91 → 145

### `evaluation-ondevice`: Available muscle groups: 0=Legs, 1=Abs Which two groups should I train today, with 3 exercises for e…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Legs and Abs","picks":[{"details":["Squats","Lunges","Leg Press"],"index":0,"name":"Legs"},{"details":["Planks","Leg Raises","Crunches"],"index":1,"name":"Abs"}],"reason":"Both are lower body focused, with legs being the primary and abs supporting core stability."}

After:

> {"label":"Legs and Abs: Core and lower body balance","picks":[{"details":["Squats","Lunges","Leg presses"],"index":0,"name":"Legs"},{"details":["Crunches","Planks","Russian twists"],"index":1,"name":"Abs"}],"reason":"Both groups support overall strength and stability."}

Output tokens: 93 → 147

### `evaluation-ondevice`: Available muscle groups: 0=Back, 1=Biceps Which two groups should I train today, with 3 exercises fo…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Pull and Biceps","picks":[{"details":["Pull-ups","Lat pulldowns","Bent-over rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Concentration curls"],"index":1,"name":"Biceps"}],"reason":"These two muscle groups are part of the pull training day, focusing on back and arm strength."}

After:

> {"label":"Back and Biceps: Pull and Curl Day","picks":[{"details":["Pull-ups","Lat pull-downs","Bent-over rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Concentration curls"],"index":1,"name":"Biceps"}],"reason":"Both groups are part of the pull training category."}

Output tokens: 109 → 151

### `evaluation-ondevice`: Available muscle groups: 0=Back, 1=Biceps Which two groups should I train today, with 3 exercises fo…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Pull and Biceps","picks":[{"details":["Pull-ups","Lat pulldowns","Bent-over rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Concentration curls"],"index":1,"name":"Biceps"}],"reason":"These two muscle groups are part of the pull training day, focusing on back and arm strength."}

After:

> {"label":"Back and Biceps: Pull and Curl Day","picks":[{"details":["Pull-ups","Lat pull-downs","Bent-over rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Concentration curls"],"index":1,"name":"Biceps"}],"reason":"Both groups are part of the pull training category."}

Output tokens: 109 → 151

### `evaluation-ondevice`: Available muscle groups: 0=Back, 1=Biceps Which two groups should I train today, with 3 exercises fo…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Pull and Biceps","picks":[{"details":["Pull-ups","Lat pulldowns","Bent-over rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Concentration curls"],"index":1,"name":"Biceps"}],"reason":"These two muscle groups are part of the pull training day, focusing on back and arm strength."}

After:

> {"label":"Back and Biceps: Pull and Curl Day","picks":[{"details":["Pull-ups","Lat pull-downs","Bent-over rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Concentration curls"],"index":1,"name":"Biceps"}],"reason":"Both groups are part of the pull training category."}

Output tokens: 109 → 151

### `evaluation-ondevice`: Available muscle groups: 0=Legs, 1=Core Which two groups should I train today, with 3 exercises for …

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Legs and Core","picks":[{"details":["Squats","Lunges","Leg Press"],"index":0,"name":"Legs"},{"details":["Planks","Leg Raises","Russian Twists"],"index":1,"name":"Core"}],"reason":"Both are lower body focused, with Legs emphasizing strength and Core supporting stability."}

After:

> {"label":"Legs and Core: Balanced strength and stability","picks":[{"details":["Squats","Lunges","Leg presses"],"index":0,"name":"Legs"},{"details":["Planks","Russian twists","Leg raises"],"index":1,"name":"Core"}],"reason":"Both groups support overall physical performance and recovery."}

Output tokens: 99 → 145

### `evaluation-ondevice`: Available ingredients: 0=Pasta, 1=Tomatoes Which two ingredients should I cook with tonight, with 3 …

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Italian Ingredients","picks":[{"details":["Spaghetti Carbonara","Penne alla Vodka","Lasagna"],"index":0,"name":"Pasta"},{"details":["Tomato Basil Soup","Caprese Salad","Tomato Risotto"],"index":1,"name":"Tomatoes"}],"reason":"These two ingredients are both staples in Italian cuisine, forming the foundation for classic dishes."}

After:

> {"label":"Pasta and Tomatoes: Italian classics","picks":[{"details":["Spaghetti carbonara","Lasagna","Pasta primavera"],"index":0,"name":"Pasta"},{"details":["Tomato bruschetta","Pasta with tomato sauce","Caprese salad"],"index":1,"name":"Tomatoes"}],"reason":"Both ingredients are staples of Italian cuisine, making them a perfect pairing."}

Output tokens: 101 → 151

### `evaluation-ondevice`: Available ingredients: 0=Rice, 1=Miso Which two ingredients should I cook with tonight, with 3 dishe…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Japanese staples","picks":[{"details":["Japanese rice balls","Sushi","Rice porridge"],"index":0,"name":"Rice"},{"details":["Miso soup","Miso ramen","Miso tofu bowl"],"index":1,"name":"Miso"}],"reason":"Both ingredients are core components in traditional Japanese cuisine."}

After:

> {"label":"Asian Comfort Foods","picks":[{"details":["Sushi","Rice Pilaf","Coconut Rice"],"index":0,"name":"Rice"},{"details":["Miso Soup","Miso Marinade","Miso Glaze"],"index":1,"name":"Miso"}],"reason":"Rice and miso complement each other in Asian cuisine."}

Output tokens: 91 → 145

### `evaluation-ondevice`: Available ingredients: 0=Tortillas, 1=Avocado Which two ingredients should I cook with tonight, with…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Tortillas and Avocado","picks":[{"details":["Tacos","Burritos","Nachos"],"index":0,"name":"Tortillas"},{"details":["Guacamole","Avocado Toast","Mexican Salad"],"index":1,"name":"Avocado"}],"reason":"Both ingredients are key components in Mexican cuisine, forming the base and flavor elements for several traditional dishes."}

After:

> {"label":"Tortillas and Avocado: Mexican flavors","picks":[{"details":["tacos","burritos","quesadillas"],"index":0,"name":"tortillas"},{"details":["guacamole","avocado toast","avocado salad"],"index":1,"name":"avocado"}],"reason":"Both ingredients are key to Mexican cuisine."}

Output tokens: 101 → 147

### `evaluation-ondevice`: Available ingredients: 0=Tortillas, 1=Avocado Which two ingredients should I cook with tonight, with…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Tortillas and Avocado","picks":[{"details":["Tacos","Burritos","Nachos"],"index":0,"name":"Tortillas"},{"details":["Guacamole","Avocado Toast","Mexican Salad"],"index":1,"name":"Avocado"}],"reason":"Both ingredients are key components in Mexican cuisine, forming the base and flavor elements for several traditional dishes."}

After:

> {"label":"Tortillas and Avocado: Mexican flavors","picks":[{"details":["tacos","burritos","quesadillas"],"index":0,"name":"tortillas"},{"details":["guacamole","avocado toast","avocado salad"],"index":1,"name":"avocado"}],"reason":"Both ingredients are key to Mexican cuisine."}

Output tokens: 101 → 147

### `evaluation-ondevice`: Available ingredients: 0=Tofu, 1=Miso Which two ingredients should I cook with tonight, with 3 dishe…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Japanese Ingredients","picks":[{"details":["Tofu Stir-fry","Tofu and Vegetable Skewers","Crispy Tofu Bowl"],"index":0,"name":"Tofu"},{"details":["Miso Soup","Miso-Glazed Salmon","Miso Noodles"],"index":1,"name":"Miso"}],"reason":"Both tofu and miso are core components of Japanese cuisine, forming the foundation for several traditional dishes."}

After:

> {"label":"Tofu and Miso: Asian fusion","picks":[{"details":["Tofu stir-fry","Tofu curry","Tofu scramble"],"index":0,"name":"Tofu"},{"details":["Miso soup","Miso glaze","Miso pasta"],"index":1,"name":"Miso"}],"reason":"Both ingredients offer umami depth for diverse Asian-inspired dishes."}

Output tokens: 117 → 159

### `evaluation-ondevice`: Available ingredients: 0=Rice, 1=Nori Which two ingredients should I cook with tonight, with 3 dishe…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Japanese cuisine","picks":[{"details":["Japanese rice balls","Sushi","Rice porridge"],"index":0,"name":"Rice"},{"details":["Nori rolls","Nori popcorn","Nori chips"],"index":1,"name":"Nori"}],"reason":"Both ingredients are staples in Japanese cooking, forming the foundation for traditional and modern dishes."}

After:

> {"label":"Rice and Nori: Asian fusion","picks":[{"details":["Sushi","Rice Pilaf","Coconut Rice"],"index":0,"name":"Rice"},{"details":["Sushi Rolls","Nori Snacks","Seaweed Salad"],"index":1,"name":"Nori"}],"reason":"Both ingredients are key components of Asian cuisine."}

Output tokens: 93 → 145

### `ondevice-gym-all-fresh`: Available muscle groups: 0=Chest, 1=Shoulders, 2=Triceps Which two groups should I train today, with…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Push Training","picks":[{"details":["Bench Press","Push-ups","Chest Fly"],"index":0,"name":"Chest"},{"details":["Lateral Raises","Front Raises","Overhead Press"],"index":1,"name":"Shoulders"}],"reason":"Chest and shoulders are both part of a push training day."}

After:

> {"label":"Push day: chest and shoulders","picks":[{"details":["Bench press","Push-ups","Chest fly"],"index":0,"name":"Chest"},{"details":["Shoulder press","Lateral raises","Front raises"],"index":1,"name":"Shoulders"}],"reason":"Both groups are part of the push training category."}

Output tokens: 91 → 145

### `ondevice-gym-legs-least-recent`: Available muscle groups: 0=Legs, 1=Abs Which two groups should I train today, with 3 exercises for e…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Legs and Abs","picks":[{"details":["Squats","Lunges","Leg Press"],"index":0,"name":"Legs"},{"details":["Planks","Leg Raises","Crunches"],"index":1,"name":"Abs"}],"reason":"Both are lower body focused, with legs being the primary and abs supporting core stability."}

After:

> {"label":"Legs and Abs: Core and lower body balance","picks":[{"details":["Squats","Lunges","Leg presses"],"index":0,"name":"Legs"},{"details":["Crunches","Planks","Russian twists"],"index":1,"name":"Abs"}],"reason":"Both groups support overall strength and stability."}

Output tokens: 93 → 147

### `ondevice-gym-no-push`: Available muscle groups: 0=Back, 1=Biceps Which two groups should I train today, with 3 exercises fo…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Pull and Biceps","picks":[{"details":["Pull-ups","Lat pulldowns","Bent-over rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Concentration curls"],"index":1,"name":"Biceps"}],"reason":"These two muscle groups are part of the pull training day, focusing on back and arm strength."}

After:

> {"label":"Back and Biceps: Pull and Curl Day","picks":[{"details":["Pull-ups","Lat pull-downs","Bent-over rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Concentration curls"],"index":1,"name":"Biceps"}],"reason":"Both groups are part of the pull training category."}

Output tokens: 109 → 151

### `ondevice-gym-one-pair`: Available muscle groups: 0=Back, 1=Biceps Which two groups should I train today, with 3 exercises fo…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Pull and Biceps","picks":[{"details":["Pull-ups","Lat pulldowns","Bent-over rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Concentration curls"],"index":1,"name":"Biceps"}],"reason":"These two muscle groups are part of the pull training day, focusing on back and arm strength."}

After:

> {"label":"Back and Biceps: Pull and Curl Day","picks":[{"details":["Pull-ups","Lat pull-downs","Bent-over rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Concentration curls"],"index":1,"name":"Biceps"}],"reason":"Both groups are part of the pull training category."}

Output tokens: 109 → 151

### `ondevice-gym-own-names`: Available muscle groups: 0=Legs, 1=Core Which two groups should I train today, with 3 exercises for …

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Legs and Core","picks":[{"details":["Squats","Lunges","Leg Press"],"index":0,"name":"Legs"},{"details":["Planks","Leg Raises","Russian Twists"],"index":1,"name":"Core"}],"reason":"Both are lower body focused, with Legs emphasizing strength and Core supporting stability."}

After:

> {"label":"Legs and Core: Balanced strength and stability","picks":[{"details":["Squats","Lunges","Leg presses"],"index":0,"name":"Legs"},{"details":["Planks","Russian twists","Leg raises"],"index":1,"name":"Core"}],"reason":"Both groups support overall physical performance and recovery."}

Output tokens: 99 → 145

### `ondevice-gym-pull-least-recent`: Available muscle groups: 0=Back, 1=Biceps Which two groups should I train today, with 3 exercises fo…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Pull and Biceps","picks":[{"details":["Pull-ups","Lat pulldowns","Bent-over rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Concentration curls"],"index":1,"name":"Biceps"}],"reason":"These two muscle groups are part of the pull training day, focusing on back and arm strength."}

After:

> {"label":"Back and Biceps: Pull and Curl Day","picks":[{"details":["Pull-ups","Lat pull-downs","Bent-over rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Concentration curls"],"index":1,"name":"Biceps"}],"reason":"Both groups are part of the pull training category."}

Output tokens: 109 → 151

### `ondevice-meals-all-fresh`: Available ingredients: 0=Pasta, 1=Tomatoes Which two ingredients should I cook with tonight, with 3 …

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Italian Ingredients","picks":[{"details":["Spaghetti Carbonara","Penne alla Vodka","Lasagna"],"index":0,"name":"Pasta"},{"details":["Tomato Basil Soup","Caprese Salad","Tomato Risotto"],"index":1,"name":"Tomatoes"}],"reason":"These two ingredients are both staples in Italian cuisine, forming the foundation for classic dishes."}

After:

> {"label":"Pasta and Tomatoes: Italian classics","picks":[{"details":["Spaghetti carbonara","Lasagna","Pasta primavera"],"index":0,"name":"Pasta"},{"details":["Tomato bruschetta","Pasta with tomato sauce","Caprese salad"],"index":1,"name":"Tomatoes"}],"reason":"Both ingredients are staples of Italian cuisine, making them a perfect pairing."}

Output tokens: 101 → 151

### `ondevice-meals-japanese-least-recent`: Available ingredients: 0=Rice, 1=Miso Which two ingredients should I cook with tonight, with 3 dishe…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Japanese staples","picks":[{"details":["Japanese rice balls","Sushi","Rice porridge"],"index":0,"name":"Rice"},{"details":["Miso soup","Miso ramen","Miso tofu bowl"],"index":1,"name":"Miso"}],"reason":"Both ingredients are core components in traditional Japanese cuisine."}

After:

> {"label":"Asian Comfort Foods","picks":[{"details":["Sushi","Rice Pilaf","Coconut Rice"],"index":0,"name":"Rice"},{"details":["Miso Soup","Miso Marinade","Miso Glaze"],"index":1,"name":"Miso"}],"reason":"Rice and miso complement each other in Asian cuisine."}

Output tokens: 91 → 145

### `ondevice-meals-mexican-least-recent`: Available ingredients: 0=Tortillas, 1=Avocado Which two ingredients should I cook with tonight, with…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Tortillas and Avocado","picks":[{"details":["Tacos","Burritos","Nachos"],"index":0,"name":"Tortillas"},{"details":["Guacamole","Avocado Toast","Mexican Salad"],"index":1,"name":"Avocado"}],"reason":"Both ingredients are key components in Mexican cuisine, forming the base and flavor elements for several traditional dishes."}

After:

> {"label":"Tortillas and Avocado: Mexican flavors","picks":[{"details":["tacos","burritos","quesadillas"],"index":0,"name":"tortillas"},{"details":["guacamole","avocado toast","avocado salad"],"index":1,"name":"avocado"}],"reason":"Both ingredients are key to Mexican cuisine."}

Output tokens: 101 → 147

### `ondevice-meals-no-italian`: Available ingredients: 0=Tortillas, 1=Avocado Which two ingredients should I cook with tonight, with…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Tortillas and Avocado","picks":[{"details":["Tacos","Burritos","Nachos"],"index":0,"name":"Tortillas"},{"details":["Guacamole","Avocado Toast","Mexican Salad"],"index":1,"name":"Avocado"}],"reason":"Both ingredients are key components in Mexican cuisine, forming the base and flavor elements for several traditional dishes."}

After:

> {"label":"Tortillas and Avocado: Mexican flavors","picks":[{"details":["tacos","burritos","quesadillas"],"index":0,"name":"tortillas"},{"details":["guacamole","avocado toast","avocado salad"],"index":1,"name":"avocado"}],"reason":"Both ingredients are key to Mexican cuisine."}

Output tokens: 101 → 147

### `ondevice-meals-one-pair`: Available ingredients: 0=Tofu, 1=Miso Which two ingredients should I cook with tonight, with 3 dishe…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Japanese Ingredients","picks":[{"details":["Tofu Stir-fry","Tofu and Vegetable Skewers","Crispy Tofu Bowl"],"index":0,"name":"Tofu"},{"details":["Miso Soup","Miso-Glazed Salmon","Miso Noodles"],"index":1,"name":"Miso"}],"reason":"Both tofu and miso are core components of Japanese cuisine, forming the foundation for several traditional dishes."}

After:

> {"label":"Tofu and Miso: Asian fusion","picks":[{"details":["Tofu stir-fry","Tofu curry","Tofu scramble"],"index":0,"name":"Tofu"},{"details":["Miso soup","Miso glaze","Miso pasta"],"index":1,"name":"Miso"}],"reason":"Both ingredients offer umami depth for diverse Asian-inspired dishes."}

Output tokens: 117 → 159

### `ondevice-meals-own-names`: Available ingredients: 0=Rice, 1=Nori Which two ingredients should I cook with tonight, with 3 dishe…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Japanese cuisine","picks":[{"details":["Japanese rice balls","Sushi","Rice porridge"],"index":0,"name":"Rice"},{"details":["Nori rolls","Nori popcorn","Nori chips"],"index":1,"name":"Nori"}],"reason":"Both ingredients are staples in Japanese cooking, forming the foundation for traditional and modern dishes."}

After:

> {"label":"Rice and Nori: Asian fusion","picks":[{"details":["Sushi","Rice Pilaf","Coconut Rice"],"index":0,"name":"Rice"},{"details":["Sushi Rolls","Nori Snacks","Seaweed Salad"],"index":1,"name":"Nori"}],"reason":"Both ingredients are key components of Asian cuisine."}

Output tokens: 93 → 145
