# PRD Phase 2: Vision & AI Core
**Goal:** Build the Camera Screen that captures food labels and sends them to Gemini for analysis.

## 1. UI Requirements
* **Camera Screen:** Use `camera` or `mobile_scanner` package.
    * **Overlay:** Draw a translucent green square box in the center (Guide for user).
    * **Buttons:**
        * "⚡ Flash Toggle" (Top Right)
        * "🖼️ Gallery Import" (Bottom Left)
        * "🔘 Capture" (Bottom Center - Large shutter button)
* **Loading State:** When processing, show a Lottie animation of a "Scanning Radar" with text: *"Gemini is analyzing chemical composition..."*
* **Result Sheet (Modal):** A dismissible bottom sheet that displays:
    * Product Name (Editable Text)
    * Macros Row (Calories, Protein, Carbs, Fat)
    * **Safety Banner:**
        * Green background if `is_safe == true`.
        * Red background if `banned_ingredients` found.

## 2. Logic & Services
* **Gemini Service (`gemini_service.dart`):**
    * Function: `analyzeImage(File image, String userRegion)`
    * **System Prompt:** "You are a food safety expert. Analyze this image. Return JSON ONLY: { 'product_name': String, 'macros': {'cals': int, 'protein': int}, 'safety': {'halal': bool, 'banned_in_uk': bool, 'reason': String} }. If uncertain about Halal status, default to false."
* **Error Handling:** If the image is blurry, the AI must return an error code, and the UI must ask the user to "Retake Photo."

## 3. Data Wiring
* On "Save" button tap:
    * Create a `FoodLog` object.
    * Save it to Hive Box `daily_logs`.
    * Close the sheet and return to Dashboard.