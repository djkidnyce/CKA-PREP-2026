#!/bin/bash

REPO_ROOT="$HOME/CKA-PREP-2026"
PROGRESS_FILE="$REPO_ROOT/.progress"
touch "$PROGRESS_FILE"

# Extract leading question number (e.g., "Question-3 Sidecar" -> 3)
get_q_num() {
    echo "$1" | sed -nE 's/^Question-([0-9]+).*/\1/p'
}

# List all Question-* directories sorted numerically (Question-1, Question-2, ..., Question-10, Question-11)
list_sorted_questions() {
    find "$REPO_ROOT" -maxdepth 1 -type d -name "Question-*" -printf "%f\n" | sort -t'-' -k2,2n
}

# Subcommand: --record "<Question-Dir-Name>"
if [ "$1" == "--record" ] && [ -n "$2" ]; then
    Q_DIR_NAME="$(basename "$2")"
    if ! grep -qxF "$Q_DIR_NAME" "$PROGRESS_FILE"; then
        echo "$Q_DIR_NAME" >> "$PROGRESS_FILE"
    fi
    exit 0
fi

# Subcommand: --status (prints completed vs pending summary)
if [ "$1" == "--status" ]; then
    echo "=== CKA-PREP-2026 Lab Progress ==="
    while IFS= read -r qdir; do
        [ -z "$qdir" ] && continue
        if grep -qxF "$qdir" "$PROGRESS_FILE"; then
            printf "  [DONE]    %s\n" "$qdir"
        else
            printf "  [PENDING] %s\n" "$qdir"
        fi
    done < <(list_sorted_questions)
    exit 0
fi

# Default behavior: transition to the next uncompleted question after CURRENT_DIR
CURRENT_DIR="$(basename "${1:-$(pwd)}")"
CURRENT_NUM=$(get_q_num "$CURRENT_DIR")
NEXT_QUESTION_DIR=""

# 1. Prefer the immediate sequential question (N + 1) if it is not yet completed
if [ -n "$CURRENT_NUM" ]; then
    SEQ_NUM=$((CURRENT_NUM + 1))
    SEQ_CANDIDATE=$(find "$REPO_ROOT" -maxdepth 1 -type d -name "Question-${SEQ_NUM}*" -printf "%f\n" | head -n 1)
    if [ -n "$SEQ_CANDIDATE" ] && ! grep -qxF "$SEQ_CANDIDATE" "$PROGRESS_FILE"; then
        NEXT_QUESTION_DIR="$SEQ_CANDIDATE"
    fi
fi

# 2. If N + 1 is already completed, find the lowest-numbered uncompleted question
if [ -z "$NEXT_QUESTION_DIR" ]; then
    while IFS= read -r qdir; do
        [ -z "$qdir" ] && continue
        if ! grep -qxF "$qdir" "$PROGRESS_FILE"; then
            NEXT_QUESTION_DIR="$qdir"
            break
        fi
    done < <(list_sorted_questions)
fi

if [ -z "$NEXT_QUESTION_DIR" ]; then
    echo "All available questions in $REPO_ROOT are marked completed!"
    exit 0
fi

cd "$REPO_ROOT" || exit 1
echo -e "\nTransitioning to $NEXT_QUESTION_DIR..."

if [ -f "scripts/run-question.sh" ]; then
    echo -e "Executing: bash scripts/run-question.sh \"$NEXT_QUESTION_DIR\"\n"
    bash scripts/run-question.sh "$NEXT_QUESTION_DIR"
else
    echo "Error: 'scripts/run-question.sh' not found in $REPO_ROOT"
    exit 1
fi
