#!/bin/bash

REPO_ROOT="$HOME/CKA-PREP-2026"
PROGRESS_FILE="$REPO_ROOT/.progress"
Q_DIR_NAME="$(basename "${1:-$(pwd)}")"
Q_PATH="$REPO_ROOT/$Q_DIR_NAME"

if [ ! -d "$Q_PATH" ]; then
    echo "Error: Question directory '$Q_PATH' not found."
    exit 1
fi

echo -e "\n==> Resetting '$Q_DIR_NAME' for a fresh start..."

# 1. Run per-question Cleanup.bash if it exists
if [ -f "$Q_PATH/Cleanup.bash" ]; then
    echo "==> Running Cleanup.bash..."
    bash "$Q_PATH/Cleanup.bash"
else
    echo "Warning: No Cleanup.bash found in '$Q_DIR_NAME'. Skipping resource deletion."
    echo "         Create '$Q_DIR_NAME/Cleanup.bash' to automatically remove lab resources."
fi

# 2. Remove the question from .progress so it is marked pending again
if [ -f "$PROGRESS_FILE" ]; then
    grep -vxF "$Q_DIR_NAME" "$PROGRESS_FILE" > "${PROGRESS_FILE}.tmp" && mv "${PROGRESS_FILE}.tmp" "$PROGRESS_FILE"
    echo "==> Removed '$Q_DIR_NAME' from .progress"
fi

# 3. Re-run LabSetUp.bash and reprint Questions.bash
cd "$REPO_ROOT" || exit 1
if [ -f "scripts/run-question.sh" ]; then
    echo "==> Re-initializing '$Q_DIR_NAME'..."
    bash scripts/run-question.sh "$Q_DIR_NAME"
else
    echo "Error: 'scripts/run-question.sh' not found."
    exit 1
fi
