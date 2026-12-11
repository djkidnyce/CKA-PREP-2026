#!/bin/bash
set -e

REPO_ROOT="$HOME/CKA-PREP-2026"

python3 - << 'PY'
import glob, os, re

repo_root = os.path.expanduser("~/CKA-PREP-2026")
vs_files = sorted(glob.glob(os.path.join(repo_root, "Question-*", "VerifySolution.bash")))

transition_block = '''# Record completion in local .progress file
REPO_ROOT="$HOME/CKA-PREP-2026"
CUR_Q_DIR="$(basename "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)")"
if [ -f "$REPO_ROOT/scripts/next-question.sh" ]; then
    bash "$REPO_ROOT/scripts/next-question.sh" --record "$CUR_Q_DIR"
fi

# Interactive Transition Prompt (routes via .progress + next-question.sh)
read -p "Would you like to move to the next uncompleted question? (y/n): " choice

case "$choice" in
  [yY][eE][sS]|[yY])
    if [ -f "$REPO_ROOT/scripts/next-question.sh" ]; then
        NEXT_DIR=$(bash "$REPO_ROOT/scripts/next-question.sh" --resolve "$CUR_Q_DIR")
        bash "$REPO_ROOT/scripts/next-question.sh" "$CUR_Q_DIR"
        if [ -n "$NEXT_DIR" ] && [ -d "$REPO_ROOT/$NEXT_DIR" ]; then
            cd "$REPO_ROOT/$NEXT_DIR" || { return 1 2>/dev/null || exit 1; }
            if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
                exec bash
            fi
        fi
    else
        echo -e "${RED}Error: '$REPO_ROOT/scripts/next-question.sh' not found.${NC}"
        return 1 2>/dev/null || exit 1
    fi
    ;;
  *)
    echo -e "\\n${BLUE}Exiting validation. Great work on ${CUR_Q_DIR}!${NC}"
    return 0 2>/dev/null || exit 0
    ;;
esac
'''

updated = 0
for path in vs_files:
    text = open(path).read()

    # Strip any prior .progress recording snippet so updates are idempotent
    text = re.sub(
        r'# Record completion in local \.progress file.*?(?=# Interactive Transition Prompt)',
        '',
        text,
        flags=re.DOTALL
    )

    # Replace the Interactive Transition Prompt block through EOF
    new_text, count = re.subn(
        r'# Interactive Transition Prompt.*',
        transition_block,
        text,
        flags=re.DOTALL
    )

    if count == 1:
        open(path, "w").write(new_text)
        os.chmod(path, 0o755)
        print(f"[UPDATED] {os.path.relpath(path, repo_root)}")
        updated += 1
    else:
        print(f"[SKIPPED] {os.path.relpath(path, repo_root)} (no standard transition marker found)")

print(f"\nDone. Updated {updated}/{len(vs_files)} VerifySolution.bash scripts.")
PY

# Verify bash syntax across all updated VerifySolution.bash files
for f in "$REPO_ROOT"/Question-*/VerifySolution.bash; do
    bash -n "$f" && echo "[SYNTAX OK] $f"
done
