# Interactive Lesson Engine Asset & Resources Report

This document outlines all visual, animation, and auditory assets utilized within the Lottie + Flame educational framework to create a high-fidelity, production-quality learning experience.

---

## 1. Lottie Animation Assets

To drive high emotional engagement, clear celebrations, and micro-interactions, the following lightweight vector Lottie compositions are integrated directly into our reusable `LessonCharacter` widget:

*   **`assets/lottie/math_buddy_idle.json`**
    *   **Purpose:** Standard idle and breathing loops for the Math Buddy companion character. Plays continuously in standard stages to provide interactive feedback and life to the interface.
    *   **Source:** LottieFiles (Free Community License)
*   **`assets/lottie/math_buddy_celebrate.json`**
    *   **Purpose:** Active jumping, dancing, and particle explosion celebrations. Played when the student answers correct, finishes a guided practice count, or completes a lesson milestone.
    *   **Source:** LottieFiles (Free Community License)

---

## 2. Flame Game Engine Sprite & Particle Resources

The 2D physics gameplay utilizes the standard Flame drawing pipelines to construct robust and responsive gaming entities:

*   **Draggable Number Bubbles:**
    *   **Render Pipeline:** Custom-painted interactive canvas components featuring 3D-like glass-gloss overlays and dynamic shadow depths.
    *   **Animations:** Sinusoidal floatation idle logic, spring bounce on drag release, shake-wobble on incorrect matches, and a physical explosion particle effect upon successful drops.
*   **Target Answer Slot:**
    *   **Render Pipeline:** Rounded high-contrast canvas rectangle with dynamic dashed borders and smooth color highlights that active when a draggable bubble enters its bounding box.

---

## 3. Audio & Voice Narration Resources

Centralized audio playback is driven by the `InteractiveLessonAudioManager` class:

*   **System Sound Effects:**
    *   **Feedback Sounds:** Standard platform-agnostic click feedback and heavy-impact vibration/haptic cues (`SystemSound` & `HapticFeedback`).
*   **Voice Narrations & Progressive Hints:**
    *   **Voice Synthesis Engine:** **`flutter_tts`** (Text-To-Speech)
    *   **Purpose:** Fully reads aloud character greetings, mission objectives, live interactive step-by-step counting counts ("One!", "Two!", ...), and gives progressive encouraging hints to the child if they select incorrect choices.

---

## 4. Typography & Visual Badges

Standard high-quality open-source fonts are preloaded to ensure consistent look-and-feel across systems:

*   **Primary Typeface:** **`GoogleFonts.quicksand`** (or standard sans-serif system fonts)
*   **Badge Symbols:** **`GoogleFonts Material Symbols`** (integrated via custom Material 3 icon themes for high-contrast and scale accessibility).
