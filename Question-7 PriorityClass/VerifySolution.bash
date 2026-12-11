#!/bin/bash

# Formatting colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Starting Question 7 PriorityClass Verification ===${NC}"
echo -e "${BLUE}Checking directory: $(pwd)${NC}\n"

# 1. Check namespace 'priority'
echo -n "Checking namespace 'priority'... "
if ! kubectl get ns priority &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Run 'kubectl get ns' to confirm the 'priority' namespace exists."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 2. Check 'user-critical' and 'high-priority' PriorityClasses (cluster-scoped)
echo -n "Checking PriorityClass 'user-critical' and 'high-priority'... "
USER_CRIT_VAL=$(kubectl get priorityclass user-critical -o jsonpath='{.value}' 2>/dev/null)
HIGH_PRIO_VAL=$(kubectl get priorityclass high-priority -o jsonpath='{.value}' 2>/dev/null)

if [ -z "$USER_CRIT_VAL" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Base PriorityClass 'user-critical' was not found. Check 'kubectl get pc'."
    return 1 2>/dev/null || exit 1
fi

if [ -z "$HIGH_PRIO_VAL" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} PriorityClass 'high-priority' was not found. Check 'kubectl get pc'."
    return 1 2>/dev/null || exit 1
fi

EXPECTED_VAL=$((USER_CRIT_VAL - 1))
if [ "$HIGH_PRIO_VAL" -ne "$EXPECTED_VAL" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} 'high-priority' has value '${HIGH_PRIO_VAL}', expected '${EXPECTED_VAL}' (1 less than 'user-critical'=${USER_CRIT_VAL})."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (user-critical=${USER_CRIT_VAL}, high-priority=${HIGH_PRIO_VAL})${NC}"

# 3. Check Deployment 'busybox-logger' in 'priority' namespace
echo -n "Checking Deployment 'busybox-logger' spec.template.spec.priorityClassName... "
DEPLOY_PC=$(kubectl get deployment busybox-logger -n priority -o jsonpath='{.spec.template.spec.priorityClassName}' 2>/dev/null)
WRONG_LABEL=$(kubectl get deployment busybox-logger -n priority -o jsonpath='{.spec.template.metadata.labels.priorityClassName}' 2>/dev/null)

if [ -n "$WRONG_LABEL" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} 'priorityClassName' is set under 'spec.template.metadata.labels'. Move it under 'spec.template.spec'."
    return 1 2>/dev/null || exit 1
fi

if [ "$DEPLOY_PC" != "high-priority" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Check 'spec.template.spec.priorityClassName' on Deployment 'busybox-logger' in namespace 'priority' (currently '${DEPLOY_PC:-none}')."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 4. Check running Pod in 'priority' namespace picked up 'high-priority'
echo -n "Checking running Pod 'busybox-logger' PriorityClass and rollout status... "
if ! kubectl rollout status deployment/busybox-logger -n priority --timeout=15s &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Deployment rollout is not complete. Run 'kubectl get pods -n priority' and 'kubectl describe rs -n priority'."
    return 1 2>/dev/null || exit 1
fi

POD_NAME=$(kubectl get pods -n priority -l app=busybox-logger --field-selector=status.phase=Running -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
if [ -z "$POD_NAME" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} No Running pod found with label 'app=busybox-logger' in namespace 'priority'."
    return 1 2>/dev/null || exit 1
fi

POD_PC=$(kubectl get pod "$POD_NAME" -n priority -o jsonpath='{.spec.priorityClassName}' 2>/dev/null)
POD_PRIO=$(kubectl get pod "$POD_NAME" -n priority -o jsonpath='{.spec.priority}' 2>/dev/null)

if [ "$POD_PC" != "high-priority" ] || [ "$POD_PRIO" != "$EXPECTED_VAL" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Pod '${POD_NAME}' has priorityClassName='${POD_PC:-none}' and priority='${POD_PRIO:-none}'. Check 'kubectl describe pod ${POD_NAME} -n priority'."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (Pod: ${POD_NAME}, PriorityClass: ${POD_PC}, Value: ${POD_PRIO})${NC}"

echo -e "\n${GREEN}====================================================${NC}"
echo -e "${GREEN} SUCCESS: Question 7 PriorityClass verified!${NC}"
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
