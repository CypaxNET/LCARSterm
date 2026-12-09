#!/bin/bash
# Runs qmllint on all QML files and writes the result to build/qmllint.txt and build/qmllint.json.
# Usage (Git Bash): bash tools/qmllint.sh
cd "$(dirname "$0")/.."
QMLLINT="${QMLLINT:-/c/Qt/6.8.3/mingw_64/bin/qmllint.exe}"
# generated QML modules of the build (see QT_QML_OUTPUT_DIRECTORY in CMakeLists.txt)
QML_BUILD="${QML_BUILD:-build/Desktop_Qt_6_8_3_MinGW_64_bit_Debug/qml}"
mkdir -p build
# QML files of the app, but those of the QML module LCARS from the build copy,
# so that qmllint sees them as part of the module
{ find src -name '*.qml' -not -path 'src/LCARS/*' -not -path '*/example_project/*'; ls "$QML_BUILD"/LCARS/*.qml; } | sort > build/qmllint_files.txt
# text output for reading, JSON output for evaluation (with --json there is no text output)
"$QMLLINT" -I "$QML_BUILD" -I src $(cat build/qmllint_files.txt) > build/qmllint.txt 2>&1
"$QMLLINT" -I "$QML_BUILD" -I src --json build/qmllint.json $(cat build/qmllint_files.txt) > /dev/null 2>&1
echo "$(wc -l < build/qmllint_files.txt) files, $(grep -c '^Warning\|^Error\|^Info' build/qmllint.txt) messages"
