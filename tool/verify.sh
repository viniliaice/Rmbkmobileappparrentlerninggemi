#!/bin/bash
set -e

echo "======================================"
echo "      🚀 CI INTEGRITY VERIFICATION     "
echo "======================================"

echo "1. Checking code formatting..."
dart format --output=none --set-exit-if-changed .

echo "2. Running static analysis..."
flutter analyze

echo "3. Running all unit and widget tests..."
flutter test

echo "4. Running curriculum validation..."
flutter test test/curriculum_validator_test.dart

echo "======================================"
echo "   🎉 INTEGRITY VERIFICATION PASSED 🎉 "
echo "======================================"
