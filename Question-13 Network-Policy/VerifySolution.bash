#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$HOME/CKA-PREP-2026"

echo -e "${BLUE}=== Starting Question 13 NetworkPolicy Verification ===${NC}"
echo -e "${BLUE}Checking directory: ${SCRIPT_DIR}${NC}\n"

# 1. Check namespaces 'frontend' and 'backend'
echo -n "Checking namespaces 'frontend' and 'backend'... "
if ! kubectl get ns frontend &>/dev/null || ! kubectl get ns backend &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Ensure both 'frontend' and 'backend' namespaces exist. Re-run LabSetUp.bash if needed."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 2. Check deployments and backend service
echo -n "Checking 'backend-deployment', 'backend-service', and 'frontend-deployment'... "
BE_READY=$(kubectl -n backend get deployment backend-deployment -o jsonpath='{.status.readyReplicas}' 2>/dev/null)
FE_READY=$(kubectl -n frontend get deployment frontend-deployment -o jsonpath='{.status.readyReplicas}' 2>/dev/null)
BE_SVC_PORT=$(kubectl -n backend get svc backend-service -o jsonpath='{.spec.ports[0].port}' 2>/dev/null)

if [ "${BE_READY:-0}" -lt 1 ] || [ "${FE_READY:-0}" -lt 1 ] || [ "$BE_SVC_PORT" != "80" ]; then
    echo -e "${RED}FAILED (backend ready=${BE_READY:-0}, frontend ready=${FE_READY:-0}, svc port=${BE_SVC_PORT:-none})${NC}"
    echo -e "${YELLOW}Hint:${NC} Ensure both deployments have at least 1 Ready replica and 'backend-service' exposes port 80."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 3. Ensure overly permissive policies (policy-x, policy-y) are NOT applied
echo -n "Checking that 'policy-x' and 'policy-y' are NOT applied in 'backend'... "
if kubectl -n backend get networkpolicy policy-x &>/dev/null; then
    echo -e "${RED}FAILED (found policy-x)${NC}"
    echo -e "${YELLOW}Hint:${NC} 'policy-x' allows all ingress traffic to all pods in 'backend'. Delete it and apply the least permissive policy."
    return 1 2>/dev/null || exit 1
fi
if kubectl -n backend get networkpolicy policy-y &>/dev/null; then
    echo -e "${RED}FAILED (found policy-y)${NC}"
    echo -e "${YELLOW}Hint:${NC} 'policy-y' allows traffic from the entire 172.16.0.0/16 CIDR. Delete it and apply the least permissive policy."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 4. Check that policy-z IS applied in namespace 'backend'
echo -n "Checking NetworkPolicy 'policy-z' exists in namespace 'backend'... "
if ! kubectl -n backend get networkpolicy policy-z &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Apply ./network-policy-3.yaml (policy-z) into the 'backend' namespace."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 5. Validate policy-z spec (targets app=backend, Ingress, port TCP 80, frontend selectors)
echo -n "Checking 'policy-z' spec (podSelector, policyTypes, ingress rules)... "
POD_SEL=$(kubectl -n backend get networkpolicy policy-z -o jsonpath='{.spec.podSelector.matchLabels.app}' 2>/dev/null)
POL_TYPES=$(kubectl -n backend get networkpolicy policy-z -o jsonpath='{.spec.policyTypes[*]}' 2>/dev/null)
ING_PROTO=$(kubectl -n backend get networkpolicy policy-z -o jsonpath='{.spec.ingress[0].ports[0].protocol}' 2>/dev/null)
ING_PORT=$(kubectl -n backend get networkpolicy policy-z -o jsonpath='{.spec.ingress[0].ports[0].port}' 2>/dev/null)
FROM_JSON=$(kubectl -n backend get networkpolicy policy-z -o jsonpath='{.spec.ingress[0].from}' 2>/dev/null)

if [ "$POD_SEL" != "backend" ]; then
    echo -e "${RED}FAILED (podSelector app='${POD_SEL}')${NC}"
    echo -e "${YELLOW}Hint:${NC} 'policy-z' should select pods with label app=backend."
    return 1 2>/dev/null || exit 1
fi
if ! echo "$POL_TYPES" | grep -qw "Ingress"; then
    echo -e "${RED}FAILED (policyTypes='${POL_TYPES}')${NC}"
    echo -e "${YELLOW}Hint:${NC} 'policy-z' must include 'Ingress' under spec.policyTypes."
    return 1 2>/dev/null || exit 1
fi
if [ "$ING_PROTO" != "TCP" ] || [ "$ING_PORT" != "80" ]; then
    echo -e "${RED}FAILED (protocol='${ING_PROTO}', port='${ING_PORT}')${NC}"
    echo -e "${YELLOW}Hint:${NC} 'policy-z' must allow TCP port 80."
    return 1 2>/dev/null || exit 1
fi
if ! echo "$FROM_JSON" | grep -q "frontend"; then
    echo -e "${RED}FAILED (missing frontend selector in ingress.from)${NC}"
    echo -e "${YELLOW}Hint:${NC} Ensure 'policy-z' restricts ingress traffic to the frontend namespace/pods."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (app=backend, Ingress TCP/80, frontend selectors)${NC}"

echo -e "\n${GREEN}====================================================${NC}"
echo -e "${GREEN} SUCCESS: Question 13 NetworkPolicy verified!${NC}"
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
