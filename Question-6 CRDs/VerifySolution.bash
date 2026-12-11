#!/bin/bash

# Formatting colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Starting Question 6 CRDs Verification ===${NC}"
echo -e "${BLUE}Checking directory: $(pwd)${NC}\n"

# 1. Check that cert-manager CRDs exist in the cluster
echo -n "Checking cert-manager CRDs in cluster... "
CRD_LIST=$(kubectl get crd -o name 2>/dev/null | grep "cert-manager.io")
if [ -z "$CRD_LIST" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Run 'kubectl get crd' to check if any 'cert-manager.io' CustomResourceDefinitions are installed in the cluster."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 2. Check for the exported cert-manager CRD list file in pwd
echo -n "Checking for CRD list file in current directory... "
CRD_FILE=""
for candidate in ./resources.yaml ./crds.yaml ./cert-manager-crds.yaml ./cert-manager.yaml; do
    if [ -f "$candidate" ]; then
        CRD_FILE="$candidate"
        break
    fi
done

if [ -z "$CRD_FILE" ]; then
    # Fallback: search any .yaml/.yml/.txt file in pwd mentioning cert-manager.io
    for f in ./*.yaml ./*.yml ./*.txt; do
        [ -f "$f" ] || continue
        if grep -q "cert-manager.io" "$f" 2>/dev/null; then
            CRD_FILE="$f"
            break
        fi
    done
fi

if [ -z "$CRD_FILE" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Check your current working directory ('ls -la') for the output file containing the 'cert-manager.io' CRD list."
    return 1 2>/dev/null || exit 1
fi

if ! grep -q "cert-manager.io" "$CRD_FILE" 2>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Inspect '$CRD_FILE'—it exists in '$(pwd)' but does not contain the 'cert-manager.io' CRD entries."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK ($CRD_FILE)${NC}"

# 3. Check for the subject field documentation file in pwd
echo -n "Checking for 'subject' documentation file in current directory... "
DOC_FILE=""
for candidate in ./subject.yaml ./subject.txt ./cert-subject.yaml ./certificate-subject.yaml; do
    if [ -f "$candidate" ]; then
        DOC_FILE="$candidate"
        break
    fi
done

if [ -z "$DOC_FILE" ]; then
    # Fallback: look for a second file in pwd containing kubectl explain output for subject
    for f in ./*.yaml ./*.yml ./*.txt; do
        [ -f "$f" ] || continue
        [ "$f" = "$CRD_FILE" ] && continue
        if grep -qi "subject" "$f" 2>/dev/null; then
            DOC_FILE="$f"
            break
        fi
    done
fi

if [ -z "$DOC_FILE" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Check '$(pwd)' for the output file where you saved the 'kubectl explain' documentation for the Certificate 'subject' field."
    return 1 2>/dev/null || exit 1
fi

if ! grep -qiE "FIELDS:|DESCRIPTION:|subject" "$DOC_FILE" 2>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Inspect '$DOC_FILE' in '$(pwd)' and verify it contains the field documentation output from 'kubectl explain'."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK ($DOC_FILE)${NC}"

echo -e "\n${GREEN}====================================================${NC}"
echo -e "${GREEN} SUCCESS: Question 6 CRDs verified!${NC}"
echo -e "${GREEN}====================================================${NC}\n"

# Record completion in local .progress file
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
    echo -e "
${BLUE}Exiting validation. Great work on ${CUR_Q_DIR}!${NC}"
    return 0 2>/dev/null || exit 0
    ;;
esac
