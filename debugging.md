
# 🛠️ Debugging & Feature Request: Phase 3.5

**Summary:** The app is stable, but we need to implement user-defined goals, custom recipe creation, and smart caching for scanned items to reduce API calls.

## 1. 🎯 Feature: Editable Daily Goals

**Current State:** Goals are hardcoded (150g Protein, 2000 Kcal).
**Requirement:** Allow the user to set their own targets.

**Tasks for Agent:**

1. **Update `UserPreferences` Model:** Ensure the Hive box `user_settings` has fields for `target_calories` (int) and `target_protein` (int).
2. **Settings UI:**
* In `ProfileScreen` (or a new settings dialog), add two input fields: "Daily Calorie Goal" and "Daily Protein Goal".
* Pre-fill them with current values.
* **Save Logic:** On save, update the Hive box and refresh the `DailyProgressProvider` immediately so the dashboard rings update.


3. **Dashboard Logic:** Update the Home Screen rings to calculate progress based on these *dynamic* variables, not hardcoded constants.

---

## 2. 🍳 Feature: Custom Recipes (The "Rice Pizza" Fix)

**Current State:** User can only "Scan" or "Type". Unique meals like "Rice Pizza" are hallucinated by Gemini as generic pizza.
**Requirement:** Add a "Custom" flow to manually define and save complex meals.

**Tasks for Agent:**

1. **UI Update (FAB):**
* Update the Home Screen Floating Action Button (FAB) to show **3 Options** instead of 2:
1. 📸 **Scan**
2. ✍️ **Type** (AI)
3. 🧑‍🍳 **Custom** (New!)




2. **Create `CustomRecipeScreen`:**
* Fields: `Name` (String), `Calories` (int), `Protein` (int), `Carbs` (int), `Fat` (int).
* Action: "Save Recipe".
* **Logic:** Save this object to a new Hive box called `custom_recipes`.


3. **Integrate into Logger:**
* When the user clicks the "Custom" button, show a list of their saved recipes.
* Tapping a recipe logs it immediately to the day (no API call needed).



---

## 3. 🧠 Feature: Smart Caching (Scan-to-Save)

**Current State:** Scanning "Pintola Peanut Butter" hits the API every time.
**Requirement:** If I scan a product effectively, save it to my "Custom Recipes" automatically so I can find it later by typing.

**Tasks for Agent:**

1. **Update Scanner Logic (`gemini_service.dart`):**
* When a user successfully scans a product and taps "Log Food":
* **Action:** *Silently* create a copy of this food item and save it to the `custom_recipes` Hive box.
* *Note:* Use the `product_name` from the scan as the key.


2. **Update NLP Logger (`Type` mode):**
* Before sending the text "Pintola Peanut Butter" to Gemini:
* **Step 1:** Check the `custom_recipes` Hive box for a name match (case-insensitive).
* **Step 2:** If found -> Use the local macros (Instant result ⚡).
* **Step 3:** If NOT found -> Call Gemini API.



---

### ⚠️ Implementation Note for Agent

* **Priority:** Implementing the "Smart Caching" (Feature 3) interacts with Feature 2. Ensure both features read/write from the same `custom_recipes` Hive box.
* **Search Logic:** For the local lookup, use a "fuzzy search" or "contains" check (e.g., if user types "My Rice Pizza", it should find the "Rice Pizza" recipe).

---

