#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$HOME/CKA-PREP-2026"

echo -e "${BLUE}=== Starting Question 14 StorageClass Verification ===${NC}"
echo -e "${BLUE}Checking directory: ${SCRIPT_DIR}${NC}\n"

# 1. Check StorageClass 'local-storage' exists
echo -n "Checking StorageClass 'local-storage' exists... "
if ! kubectl get storageclass local-storage &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} StorageClass 'local-storage' was not found. Create it with provisioner 'rancher.io/local-path' and volumeBindingMode 'WaitForFirstConsumer'."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 2. Check provisioner is rancher.io/local-path
echo -n "Checking provisioner ('rancher.io/local-path')... "
PROV=$(kubectl get storageclass local-storage -o jsonpath='{.provisioner}' 2>/dev/null)
if [ "$PROV" != "rancher.io/local-path" ]; then
    echo -e "${RED}FAILED (found '${PROV:-none}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Set provisioner to 'rancher.io/local-path'. Note that provisioner is immutable—delete and recreate 'local-storage' if needed."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 3. Check volumeBindingMode is WaitForFirstConsumer
echo -n "Checking volumeBindingMode ('WaitForFirstConsumer')... "
MODE=$(kubectl get storageclass local-storage -o jsonpath='{.volumeBindingMode}' 2>/dev/null)
if [ "$MODE" != "WaitForFirstConsumer" ]; then
    echo -e "${RED}FAILED (found '${MODE:-none}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Set volumeBindingMode to 'WaitForFirstConsumer'. Note that volumeBindingMode is immutable—delete and recreate 'local-storage' if needed."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 4. Check 'local-storage' is marked as default
echo -n "Checking 'local-storage' default annotation... "
IS_DEF=$(kubectl get storageclass local-storage -o jsonpath='{.metadata.annotations.storageclass\.kubernetes\.io/is-default-class}' 2>/dev/null)
IS_DEF_BETA=$(kubectl get storageclass local-storage -o jsonpath='{.metadata.annotations.storageclass\.beta\.kubernetes\.io/is-default-class}' 2>/dev/null)
if [ "$IS_DEF" != "true" ] && [ "$IS_DEF_BETA" != "true" ]; then
    echo -e "${RED}FAILED (is-default-class='${IS_DEF:-unset}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Patch 'local-storage' with annotation 'storageclass.kubernetes.io/is-default-class: \"true\"'."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (default=true)${NC}"

# 5. Ensure 'local-storage' is the ONLY default StorageClass
echo -n "Checking 'local-storage' is the ONLY default StorageClass... "
OTHER_DEFAULTS=""
while read -r sc; do
    [ -z "$sc" ] && continue
    [ "$sc" = "local-storage" ] && continue
    d1=$(kubectl get storageclass "$sc" -o jsonpath='{.metadata.annotations.storageclass\.kubernetes\.io/is-default-class}' 2>/dev/null)
    d2=$(kubectl get storageclass "$sc" -o jsonpath='{.metadata.annotations.storageclass\.beta\.kubernetes\.io/is-default-class}' 2>/dev/null)
    if [ "$d1" = "true" ] || [ "$d2" = "true" ]; then
        OTHER_DEFAULTS="${OTHER_DEFAULTS}${sc} "
    fi
done < <(kubectl get storageclass -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' 2>/dev/null)

if [ -n "$OTHER_DEFAULTS" ]; then
    echo -e "${RED}FAILED (other default StorageClass(es): ${OTHER_DEFAULTS})${NC}"
    echo -e "${YELLOW}Hint:${NC} Remove the default annotation from: ${OTHER_DEFAULTS}by patching is-default-class to \"false\"."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

echo -e "\n${GREEN}====================================================${NC}"
echo -e "${GREEN} SUCCESS: Question 14 StorageClass verified!${NC}"
echo -e "${GREEN}====================================================${NC}\n"

# Record completion in local .progress file
CUR_Q_DIR="$(basename "$SCRIPT_DIR")"
if [ -f "$REPO_ROOT/scripts/next-question.sh" ]; then
    bash "$REPO_ROOT/scripts/next-question.sh" --record "$CUR_Q_DIR"
fi

# Interactive Transition Prompt (routes via .progress + next-question.sh / reset-question.sh)
read -p "Next action — [y] next uncompleted question, [r] redo this question from scratch, [n] exit: " choice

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
  [rR]|[rR][eE][dD][oO])
    if [ -f "$REPO_ROOT/scripts/reset-question.sh" ]; then
        bash "$REPO_ROOT/scripts/reset-question.sh" "$CUR_Q_DIR"
        cd "$REPO_ROOT/$CUR_Q_DIR" || { return 1 2>/dev/null || exit 1; }
    else
        echo -e "${RED}Error: '$REPO_ROOT/scripts/reset-question.sh' not found.${NC}"
        return 1 2>/dev/null || exit 1
    fi
    ;;
  *)
    echo -e "\n${BLUE}Exiting validation. Great work on ${CUR_Q_DIR}!${NC}"
    return 0 2>/dev/null || exit 0
    ;;
esac
