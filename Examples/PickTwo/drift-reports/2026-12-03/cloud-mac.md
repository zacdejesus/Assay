# Drift report

- **Baseline:** 6B85; `com.apple.fm.language.instruct_server_v2.base_zap.generic_11.3.0`, `com.apple.fm.language.instruct_server_v2.fm_api.generic_11.170003.18`
- **Candidate:** 6C319.1; `com.apple.fm.language.instruct_server_v2.base_zap.generic_11.13.0`, `com.apple.fm.language.instruct_server_v2.fm_api.generic_11.230020.19`
- **Model assets:** different
- No pass criterion was given, so cases are only unchanged or changed.

**12 cases: 12 changed.**

| Result | Cases |
|---|---|
| Changed | 12 |

Output tokens over the compared cases: 1214 → 1278.
Time to answer over the compared cases: 15.1 s → 16.8 s (noisy: the first request of a run is much slower).

## Changed (12)

### `cloud-gym-all-fresh`: Available muscle groups: 0=Chest, 1=Shoulders, 2=Triceps Which two groups should I train today, with…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Push day","picks":[{"details":["Barbell bench press","Dumbbell flat press","Chest press machine"],"index":0,"name":"Chest"},{"details":["Triceps pushdown","Overhead dumbbell extension","Close-grip bench press"],"index":2,"name":"Triceps"}],"reason":"Chest and triceps are both part of push training."}

After:

> {"label":"Push Day","picks":[{"details":["Barbell bench press","Incline dumbbell press","Chest flyes"],"index":0,"name":"Chest"},{"details":["Overhead press","Lateral raises","Front raises"],"index":1,"name":"Shoulders"}],"reason":"Chest and shoulders are both push muscle groups trained on the same day."}

Output tokens: 101 → 93

### `cloud-gym-legs-least-recent`: Available muscle groups: 0=Legs, 1=Abs Which two groups should I train today, with 3 exercises for e…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Legs day","picks":[{"details":["Barbell back squat","Leg press","Bulgarian split squat"],"index":0,"name":"Legs"},{"details":["Hanging leg raise","Ab wheel rollout","Lying leg raise"],"index":1,"name":"Abs"}],"reason":"Both belong to the legs training day category."}

After:

> {"label":"Legs & Abs","picks":[{"details":["Leg extension","Leg curl","Leg press (feet high on platform)"],"index":0,"name":"Legs"},{"details":["Crunch","Reverse crunch","Hanging leg raise"],"index":1,"name":"Abs"}],"reason":"Both belong to the legs training day category."}

Output tokens: 91 → 99

### `cloud-gym-no-push`: Available muscle groups: 0=Back, 1=Biceps Which two groups should I train today, with 3 exercises fo…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Pull day","picks":[{"details":["Pull-ups","Bent-over rows","Seated cable rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Dumbbell hammer curls","Preacher curls"],"index":1,"name":"Biceps"}],"reason":"Both are pull muscles trained together on pull days."}

After:

> {"label":"Pull Day","picks":[{"details":["Pull-ups","Bent-over rows","Seated cable rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Preacher curls"],"index":1,"name":"Biceps"}],"reason":"Both Back and Biceps belong to the pull training day category."}


### `cloud-gym-one-pair`: Available muscle groups: 0=Back, 1=Biceps Which two groups should I train today, with 3 exercises fo…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Pull day","picks":[{"details":["Pull-ups","Bent-over rows","Seated cable rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Dumbbell hammer curls","Preacher curls"],"index":1,"name":"Biceps"}],"reason":"Both are pull muscles trained together on pull days."}

After:

> {"label":"Pull Day","picks":[{"details":["Pull-ups","Bent-over rows","Seated cable rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Preacher curls"],"index":1,"name":"Biceps"}],"reason":"Both Back and Biceps belong to the pull training day category."}


### `cloud-gym-own-names`: Available muscle groups: 0=Legs, 1=Core Which two groups should I train today, with 3 exercises for …

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Legs day","picks":[{"details":["Barbell back squat","Leg press","Leg extension"],"index":0,"name":"Legs"},{"details":["Hanging leg raise","Ab wheel rollout","Plank"],"index":1,"name":"Core"}],"reason":"Both belong to the legs training day category."}

After:

> {"label":"Legs & Core","picks":[{"details":["Leg extension","Leg curl","Seated calf raise"],"index":0,"name":"Legs"},{"details":["Hanging leg raise","Ab wheel rollout","Weighted crunch"],"index":1,"name":"Core"}],"reason":"Both belong to the Legs training day, focusing on lower body and midsection."}

Output tokens: 93 → 99

### `cloud-gym-pull-least-recent`: Available muscle groups: 0=Back, 1=Biceps Which two groups should I train today, with 3 exercises fo…

Instructions: You plan a gym session. From the numbered list of AVAILABLE muscle groups, choose EXACTLY 2 that bel…

Before:

> {"label":"Pull day","picks":[{"details":["Pull-ups","Bent-over rows","Seated cable rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Dumbbell hammer curls","Preacher curls"],"index":1,"name":"Biceps"}],"reason":"Both are pull muscles trained together on pull days."}

After:

> {"label":"Pull Day","picks":[{"details":["Pull-ups","Bent-over rows","Seated cable rows"],"index":0,"name":"Back"},{"details":["Barbell curls","Hammer curls","Preacher curls"],"index":1,"name":"Biceps"}],"reason":"Both Back and Biceps belong to the pull training day category."}


### `cloud-meals-all-fresh`: Available ingredients: 0=Pasta, 1=Tomatoes Which two ingredients should I cook with tonight, with 3 …

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Italian pair","picks":[{"details":["Spaghetti carbonara","Penne arrabbiata","Fettuccine alfredo"],"index":0,"name":"Pasta"},{"details":["Tomato bruschetta","Caprese salad","Tomato basil soup"],"index":1,"name":"Tomatoes"}],"reason":"Both are core Italian ingredients that naturally complement each other."}

After:

> {"label":"Italian","picks":[{"details":["Spaghetti Carbonara","Penne alla Vodka","Fettuccine Alfredo"],"index":0,"name":"Pasta"},{"details":["Caprese Salad","Tomato Bruschetta","Tomato Basil Soup"],"index":1,"name":"Tomatoes"}],"reason":"Pasta and tomatoes are both central to Italian cuisine."}

Output tokens: 103 → 91

### `cloud-meals-japanese-least-recent`: Available ingredients: 0=Rice, 1=Miso Which two ingredients should I cook with tonight, with 3 dishe…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Japanese staples","picks":[{"details":["Sushi rolls with seasoned rice","Rice bowl with grilled fish","Rice porridge with vegetables"],"index":0,"name":"Rice"},{"details":["Miso soup with tofu","Miso-glazed salmon","Miso ramen with noodles"],"index":1,"name":"Miso"}],"reason":"Both are core Japanese ingredients that anchor traditional dishes."}

After:

> {"label":"Japanese Rice and Miso","picks":[{"details":["Sushi rolls with seasoned rice","Japanese rice bowl with grilled fish","Rice porridge with pickled vegetables"],"index":0,"name":"Rice"},{"details":["Miso soup with seaweed and tofu","Miso-glazed grilled eggplant","Miso-marinated salmon"],"index":1,"name":"Miso"}],"reason":"Rice and miso are foundational ingredients in Japanese cuisine, complementing each other in traditional dishes."}

Output tokens: 107 → 119

### `cloud-meals-mexican-least-recent`: Available ingredients: 0=Tortillas, 1=Avocado Which two ingredients should I cook with tonight, with…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Mexican pair","picks":[{"details":["Chicken enchiladas wrapped in tortillas","Crispy beef tacos using tortillas","Cheese quesadillas on tortillas"],"index":0,"name":"Tortillas"},{"details":["Guacamole with avocado","Avocado-topped tostadas","Avocado and black bean burrito"],"index":1,"name":"Avocado"}],"reason":"Both ingredients are core to Mexican cuisine and complement each other in dishes."}

After:

> {"label":"Mexican","picks":[{"details":["Chicken enchiladas","Beef tacos","Chilaquiles"],"index":0,"name":"Tortillas"},{"details":["Guacamole with tostadas","Avocado-stuffed quesadillas","Avocado and black bean tostadas"],"index":1,"name":"Avocado"}],"reason":"Tortillas and avocado are both central to Mexican cuisine and pair well in shared dishes."}

Output tokens: 111 → 113

### `cloud-meals-no-italian`: Available ingredients: 0=Tortillas, 1=Avocado Which two ingredients should I cook with tonight, with…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Mexican pair","picks":[{"details":["Chicken enchiladas wrapped in tortillas","Crispy beef tacos using tortillas","Cheese quesadillas on tortillas"],"index":0,"name":"Tortillas"},{"details":["Guacamole with avocado","Avocado-topped tostadas","Avocado and black bean burrito"],"index":1,"name":"Avocado"}],"reason":"Both ingredients are core to Mexican cuisine and complement each other in dishes."}

After:

> {"label":"Mexican","picks":[{"details":["Chicken enchiladas","Beef tacos","Chilaquiles"],"index":0,"name":"Tortillas"},{"details":["Guacamole with tostadas","Avocado-stuffed quesadillas","Avocado and black bean tostadas"],"index":1,"name":"Avocado"}],"reason":"Tortillas and avocado are both central to Mexican cuisine and pair well in shared dishes."}

Output tokens: 111 → 113

### `cloud-meals-one-pair`: Available ingredients: 0=Tofu, 1=Miso Which two ingredients should I cook with tonight, with 3 dishe…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Japanese pair","picks":[{"details":["Tofu steak with ginger glaze","Mapo tofu","Tofu and vegetable stir-fry"],"index":0,"name":"Tofu"},{"details":["Miso soup with seaweed","Miso-glazed salmon","Miso ramen"],"index":1,"name":"Miso"}],"reason":"Both are core Japanese ingredients that complement each other in traditional dishes."}

After:

> {"label":"Japanese Cuisine","picks":[{"details":["Agedashi Tofu (crispy tofu in dashi broth)","Mapo Tofu (spicy tofu with minced meat)","Tofu Nasu Dengaku (grilled tofu and eggplant with miso glaze)"],"index":0,"name":"Tofu"},{"details":["Miso Soup with seaweed and scallions","Miso-Glazed Black Cod","Miso Ramen with pork and egg"],"index":1,"name":"Miso"}],"reason":"Tofu and Miso are both foundational ingredients in Japanese cooking."}

Output tokens: 105 → 139

### `cloud-meals-own-names`: Available ingredients: 0=Rice, 1=Nori Which two ingredients should I cook with tonight, with 3 dishe…

Instructions: You plan a home-cooked dinner. From the numbered list of AVAILABLE ingredients, choose EXACTLY 2 tha…

Before:

> {"label":"Japanese staples","picks":[{"details":["Sushi rolls with seasoned rice","Rice bowl with miso soup","Rice porridge with tofu"],"index":0,"name":"Rice"},{"details":["Hand rolls wrapped in nori","Nori-topped rice bowl","Nori soup with tofu"],"index":1,"name":"Nori"}],"reason":"Rice and nori are both core Japanese ingredients that pair naturally in dishes."}

After:

> {"label":"Japanese Rice and Nori","picks":[{"details":["Sushi rice bowl with pickled vegetables","Japanese curry rice","Rice cooked in dashi with mushrooms"],"index":0,"name":"Rice"},{"details":["Nori-wrapped rice balls (onigiri)","Nori-rolled sushi with fish and vegetables","Nori-topped rice bowls with miso soup"],"index":1,"name":"Nori"}],"reason":"Rice and nori are both foundational ingredients in Japanese cuisine, complementing each other in dishes like sushi and onigiri."}

Output tokens: 113 → 133
