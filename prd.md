# 📱 Product Requirements Document: MacroScope

Version: 2.0 (Agent-Ready)

App Name: MacroScope

Tagline: "See what you eat. Stay safe, stay strong."

Tech Stack: Flutter, Riverpod, Hive (Offline), Firebase (Auth/Sync), Gemini 1.5 Flash.

---

## 1. 🏗️ Project Architecture & Structure

**Objective:** Build a scalable, testable "Clean Architecture" codebase.

### **Folder Structure (Feature-First)**

The agent must strictly follow this directory structure:

Plaintext

# 

`lib/
├── main.dart                 # Entry point, ProviderScope setup
├── core/
│   ├── constants/            # AppColors, ApiKeys, TextStyles
│   ├── theme/                # AppTheme (Dark/Light mode logic)
│   ├── utils/                # DateFormatters, Validators, SnackBarHelpers
│   └── services/             # Global services (GeminiService, HiveService, SyncService)
├── features/
│   ├── auth/                 # LoginScreen, AuthRepository, AuthController
│   ├── dashboard/            # HomeScreen, ProgressRingWidgets, DailySummaryProvider
│   ├── scanner/              # CameraScreen, BarcodeLogic, GeminiVisionLogic
│   ├── logger/               # NaturalLanguageInput, CustomRecipeForm
│   └── profile/              # SettingsScreen, UserPreferences (Halal/Banned lists)
└── models/                   # All Freezed/JsonSerializable data models`

---

## 2. 🧠 The "Brain" (AI Logic & Prompts)

**Crucial:** The agent must use these **exact system instructions** when calling Gemini.

### **A. Vision Scanner Prompt (The "Label Reader")**

- **Trigger:** User takes a photo of a food label.
- **System Instruction:**
    
    > "You are an expert food chemist and nutritionist. Analyze the image provided (Nutrition Facts + Ingredients). Return a JSON object ONLY (no markdown).
    > 
    > 
    > JSON Structure:
    > 
    > # 
    > 
    > `{
    >   "product_name": "String",
    >   "serving_size_g": "Integer (approximate if missing)",
    >   "macros_per_100g": { "calories": Int, "protein": Double, "carbs": Double, "fat": Double },
    >   "ingredients_analysis": {
    >       "additives_found": ["E-number or Name"],
    >       "is_halal_compliant": Boolean,
    >       "banned_in_eu": Boolean,
    >       "banned_in_uk": Boolean,
    >       "banned_in_us": Boolean,
    >       "safety_warning": "String (explain why it's unsafe or banned, max 15 words)"
    >   }
    > }`
    > 
    > **Rules:** If an ingredient is ambiguous (like 'Gelatin'), assume it is NON-HALAL unless specified 'Plant-based' or 'Beef'. Flag 'Red 40', 'Potassium Bromate', and 'Titanium Dioxide' as banned in EU."
    > 

### **B. NLP Logger Prompt (The "Chat Logger")**

- **Trigger:** User types "I ate 4 eggs and a slice of bread."
- **System Instruction:**
    
    > "Extract food entities from the text. Return a JSON list.
    > 
    > 
    > JSON Structure:
    > 
    > # 
    > 
    > `[
    >   { "item": "egg", "quantity": 4, "estimated_unit": "whole", "standard_macros": { "cals": 70, "prot": 6, "carbs": 0.5, "fat": 5 } },
    >   { "item": "bread", "quantity": 1, "estimated_unit": "slice", "standard_macros": { "cals": 80, "prot": 3, "carbs": 15, "fat": 1 } }
    > ]`
    > 
    > "
    > 

---

## 3. 📱 UI/UX & User Flows

### **Screen 1: The "Command Center" (Dashboard)**

- **Top Bar:** "Good Morning, [Name]" + "Streak: 🔥 5 Days"
- **Main Widget:** A simplified "Apple Fitness" style ring system.
    - **Outer Ring (Red):** Calories (e.g., 1200 / 2500)
    - **Middle Ring (Green):** Protein (e.g., 80g / 150g)
    - **Inner Ring (Blue):** Water (e.g., 4 / 8 glasses)
- **Bottom Section:** "Recent Logs" list (Time - Food Name - Cals).
- **Floating Action Button (FAB):** A central "+" button that expands into two options:
    1. 📸 **Scan** (Opens Camera)
    2. ✍️ **Type** (Opens Text Input)

### **Screen 2: The Scanner (Camera Overlay)**

- **View:** Full-screen camera.
- **Overlay:** A scanning frame (square).
- **Logic:**
    - **Auto-Detect:** If a barcode is seen -> API Call (OpenFoodFacts).
    - **Manual Shutter:** If no barcode, user taps "Capture Label."
- **Loading State:** Show a "Scanning Particles" animation with text: *"Analyzing chemical composition..."*
- **Result Sheet:** A bottom sheet slides up displaying the Gemini JSON result. User must tap "Log This" to save.

### **Screen 3: Profile & Safety Settings**

- **Switches:**
    - `Halal Mode` (Toggle: On/Off)
    - `Vegan Mode` (Toggle: On/Off)
- **Region Selector:** Dropdown [USA, UK, EU, India].
    - *Logic:* Changing this updates the "Banned List" used by the AI.

---

## 4. 🛡️ Data & Offline Strategy (The Hard Part)

**Rule:** The app must work 100% without internet.

### **Hive Database Schema (Local)**

- **Box:** `daily_logs`
- **Box:** `user_settings`
- **Box:** `sync_queue` (Stores IDs of items that haven't reached Firebase yet).

### **Sync Logic (Background Service)**

1. **On App Start:** Check `Connectivity()`.
2. **If Online:**
    - Push all items from `sync_queue` to Firestore.
    - Pull latest `users/{uid}/logs` from Firestore where `timestamp > last_local_sync`.
3. **Conflict Resolution:** "Cloud Wins." If the server has a newer version of a log, overwrite the local version.

---

## 5. 🎨 Design System (The "Vibe")

- **Font:** `Poppins` (Google Fonts) - Clean, modern, techy.
- **Color Palette:**
    - **Primary:** `#00E5FF` (Cyan/Neon Blue) - Represents "Vision/AI".
    - **Secondary:** `#121212` (Dark Background) - App is Dark Mode by default.
    - **Accent (Safe):** `#00C853` (Green) - For "Halal/Safe" results.
    - **Accent (Danger):** `#FF1744` (Red) - For "Banned/Haram" alerts.
- **Components:** Use "Glassmorphism" for the summary cards (semitransparent blur backgrounds).

---

## 6. 🚀 Step-by-Step Implementation Plan for Agent

**Phase 1: Foundation**

1. Initialize Flutter with `riverpod`, `hive_flutter`, `camera`, `google_generative_ai`.
2. Create the `AppTheme` and basic directory structure.
3. Implement Firebase Auth & Hive initialization in `main.dart`.

Phase 2: The Core (Scanner)

4.  Build CameraScreen with barcode scanning (using mobile_scanner).

5.  Implement GeminiService: Function that accepts File image and returns FoodAnalysis object.

6.  Build the "Result Bottom Sheet" to display the AI data.

Phase 3: The Dashboard

7.  Build DailySummaryProvider that calculates totals from Hive.

8.  Create the "Progress Rings" widget using custom_painter.

Phase 4: Sync & Polish

9.  Implement the SyncRepository to push Hive data to Firestore.

10. Add the "Confetti" animation on goal completion.

---
