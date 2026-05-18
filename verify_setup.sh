#!/bin/bash

# Daily Chit Manager - Quick Verification Script
# This script verifies all components are properly installed

echo "📱 Daily Chit Manager - Environment Verification"
echo "=================================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

check_command() {
    if command -v $1 &> /dev/null; then
        echo -e "${GREEN}✓${NC} $1 installed"
        return 0
    else
        echo -e "${RED}✗${NC} $1 not found"
        return 1
    fi
}

check_version() {
    version=$($1 --version 2>&1 | head -1)
    echo -e "${GREEN}  Version:${NC} $version"
}

# Flutter Check
echo "1️⃣  Checking Flutter..."
if check_command flutter; then
    check_version "flutter"
else
    echo -e "${RED}  Flutter not installed!${NC}"
fi
echo ""

# Dart Check
echo "2️⃣  Checking Dart..."
if check_command dart; then
    check_version "dart"
else
    echo -e "${RED}  Dart not installed!${NC}"
fi
echo ""

# Android SDK Check
echo "3️⃣  Checking Android SDK..."
if [ -n "$ANDROID_HOME" ]; then
    echo -e "${GREEN}✓${NC} ANDROID_HOME set to: $ANDROID_HOME"
    
    if [ -f "$ANDROID_HOME/cmdline-tools/tools/bin/sdkmanager" ]; then
        echo -e "${GREEN}✓${NC} cmdline-tools found"
    else
        echo -e "${YELLOW}⚠${NC} cmdline-tools not found at expected location"
    fi
else
    echo -e "${RED}✗${NC} ANDROID_HOME not set"
fi
echo ""

# Java Check
echo "4️⃣  Checking Java..."
if check_command java; then
    check_version "java"
else
    echo -e "${RED}  Java not installed!${NC}"
fi
echo ""

# Gradle Check
echo "5️⃣  Checking Gradle..."
if check_command gradle; then
    check_version "gradle"
else
    echo -e "${YELLOW}⚠${NC} Gradle not in PATH (but may be available via gradlew)"
fi
echo ""

# Project Check
echo "6️⃣  Checking Flutter Project..."
if [ -f "pubspec.yaml" ]; then
    echo -e "${GREEN}✓${NC} pubspec.yaml found"
    
    if [ -d "lib" ]; then
        echo -e "${GREEN}✓${NC} lib directory found"
    fi
    
    if [ -d ".dart_tool" ]; then
        echo -e "${GREEN}✓${NC} Dependencies appear to be installed"
    else
        echo -e "${YELLOW}⚠${NC} Dependencies may not be installed (run: flutter pub get)"
    fi
else
    echo -e "${RED}✗${NC} pubspec.yaml not found - not in Flutter project directory"
fi
echo ""

# Devices Check
echo "7️⃣  Checking Connected Devices..."
flutter devices 2>/dev/null | grep -E "(device|emulator|linux)" | while read line; do
    echo -e "${GREEN}  ●${NC} $line"
done
echo ""

# Files Check
echo "8️⃣  Checking Implementation Files..."
files_to_check=(
    "lib/core/services/google_sheets_service.dart"
    "lib/core/sync/sync_manager.dart"
    "lib/core/utils/performance_optimizer.dart"
    "lib/core/db/database_optimization.dart"
    "lib/widgets/google_sheets_integration_widget.dart"
    "lib/config/google_sheets_config.dart"
    "SETUP_GUIDE.md"
    "IMPLEMENTATION_SUMMARY.md"
)

for file in "${files_to_check[@]}"; do
    if [ -f "$file" ]; then
        echo -e "${GREEN}✓${NC} $file"
    else
        echo -e "${RED}✗${NC} $file not found"
    fi
done
echo ""

# Summary
echo "=================================================="
echo "✨ Verification Complete!"
echo ""
echo "📋 Next Steps:"
echo "  1. Update lib/config/google_sheets_config.dart with your credentials"
echo "  2. Run: flutter pub get"
echo "  3. Run: flutter run"
echo ""
echo "📖 Documentation:"
echo "  • SETUP_GUIDE.md - Complete setup instructions"
echo "  • IMPLEMENTATION_SUMMARY.md - Feature overview"
echo ""
echo "=================================================="
