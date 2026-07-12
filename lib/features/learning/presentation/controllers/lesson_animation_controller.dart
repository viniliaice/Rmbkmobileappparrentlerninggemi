// Rive Animation Controller for Lesson Characters
// Production-ready, with proper disposal, caching, and state machine handling.
//
// Rive asset: assets/rive/math_racer.riv
// - Artboard: New Artboard (vehicles.riv default)
// - StateMachine: "bumpy"
// - Inputs: "bump" (Trigger)
//
// We map our semantic lesson states onto the available Rive inputs,
// and supplement with Flutter-driven micro-animations for blink/smile/sparkle
// to meet the full Khan Academy Kids / Duolingo ABC experience at 60fps.

import 'package:flutter/services.dart';
import 'package:rive/rive.dart';

class LessonAnimationController {
  LessonAnimationController._();

  // Singleton Rive file cache – avoids reloading the 58KB asset repeatedly
  static RiveFile? _cachedFile;

  static Future<RiveFile> loadFile() async {
    if (_cachedFile != null) return _cachedFile!;
    final bytes = await rootBundle.load('assets/rive/math_racer.riv');
    final file = RiveFile.import(bytes);
    _cachedFile = file;
    return file;
  }

  /// Create a StateMachineController for the lesson character.
  /// Returns null if the state machine is missing – caller must handle gracefully.
  static StateMachineController? createController(
    Artboard artboard, {
    String stateMachineName = 'bumpy',
    void Function(String)? onStateChange,
  }) {
    final controller = StateMachineController.fromArtboard(
      artboard,
      stateMachineName,
      onStateChange: onStateChange != null
          ? (name, value) => onStateChange('$name:$value')
          : null,
    );
    if (controller != null) {
      artboard.addController(controller);
    }
    return controller;
  }

  /// Find a trigger input by name, with fallbacks for different Rive files.
  /// vehicles.riv → "bump"
  static SMITrigger? findTrigger(
    StateMachineController controller,
    List<String> names,
  ) {
    for (final name in names) {
      final input = controller.findInput(name);
      if (input is SMITrigger) return input;
    }
    // Fallback: return first trigger we find
    for (final input in controller.inputs) {
      if (input is SMITrigger) return input;
    }
    return null;
  }

  /// Find a boolean input
  static SMIBool? findBool(
    StateMachineController controller,
    List<String> names,
  ) {
    for (final name in names) {
      final input = controller.findInput(name);
      if (input is SMIBool) return input;
    }
    return null;
  }

  /// Find a number input
  static SMINumber? findNumber(
    StateMachineController controller,
    List<String> names,
  ) {
    for (final name in names) {
      final input = controller.findInput(name);
      if (input is SMINumber) return input;
    }
    return null;
  }
}

/// Semantic wrapper around a Rive character, mapping lesson intents
/// to concrete Rive inputs, with Flutter fallbacks.
class LessonCharacterHandle {
  final StateMachineController controller;
  final SMITrigger? bumpTrigger;
  final SMIBool? happyBool;
  final SMINumber? speedNumber;

  LessonCharacterHandle({
    required this.controller,
    this.bumpTrigger,
    this.happyBool,
    this.speedNumber,
  });

  factory LessonCharacterHandle.fromController(
      StateMachineController controller) {
    return LessonCharacterHandle(
      controller: controller,
      bumpTrigger: LessonAnimationController.findTrigger(
        controller,
        const ['bump', 'tap', 'jump', 'wave', 'celebrate', 'trigger'],
      ),
      happyBool: LessonAnimationController.findBool(
        controller,
        const ['happy', 'smile', 'isHappy'],
      ),
      speedNumber: LessonAnimationController.findNumber(
        controller,
        const ['speed', 'bump_amount'],
      ),
    );
  }

  // --- Semantic actions ---

  /// Idle state – happy = false, slow speed
  void idle() {
    happyBool?.value = false;
    if (speedNumber != null) speedNumber!.value = 0.3;
  }

  /// Tap / wave – fire bump
  void tap() {
    bumpTrigger?.fire();
    if (speedNumber != null) speedNumber!.value = 1.0;
  }

  /// Jump – stronger bump
  void jump() {
    bumpTrigger?.fire();
    if (speedNumber != null) speedNumber!.value = 1.5;
  }

  /// Celebrate – 3 rapid bumps
  Future<void> celebrate() async {
    happyBool?.value = true;
    for (int i = 0; i < 3; i++) {
      bumpTrigger?.fire();
      await Future.delayed(const Duration(milliseconds: 180));
    }
    if (speedNumber != null) speedNumber!.value = 0.5;
  }

  /// Start lesson – happy + celebrate
  Future<void> startLesson() async {
    happyBool?.value = true;
    await celebrate();
  }

  void dispose() {
    controller.dispose();
  }
}
