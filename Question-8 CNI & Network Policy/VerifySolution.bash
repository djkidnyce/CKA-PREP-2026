#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}=== Starting Question 8 CNI & Network Policy Verification ===${NC}"
echo -e "${BLUE}Checking directory: $(pwd)${NC}\n"

# 1. Check all nodes are Ready
echo -n "Checking all Kubernetes nodes are Ready... "
NOT_READY=$(kubectl get nodes --no-headers 2>/dev/null | awk '$2 != "Ready" {print $1}')
if [ -z "$(kubectl get nodes --no-headers 2>/dev/null)" ] || [ -n "$NOT_READY" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Check 'kubectl get nodes' and 'kubectl describe node'."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 2. Check CNI configuration file exists in /etc/cni/net.d
echo -n "Checking CNI config in /etc/cni/net.d... "
CNI_CONF=$(ls /etc/cni/net.d/*.conf /etc/cni/net.d/*.conflist 2>/dev/null | head -n 1)
if [ -z "$CNI_CONF" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} No CNI configuration found in /etc/cni/net.d/."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK ($(basename "$CNI_CONF"))${NC}"

# 3. Check active CNI pods (Calico or pre-installed Flannel on your training/sandbox system)
echo -n "Checking active CNI pods... "
if kubectl get pods -A --no-headers 2>/dev/null | grep -qE "calico-node|tigera-operator"; then
    echo -e "${GREEN}OK (Calico active - supports pod networking + NetworkPolicy enforcement)${NC}"
elif kubectl get pods -n kube-flannel --no-headers 2>/dev/null | grep -q "Running"; then
    echo -e "${GREEN}OK (Pre-installed Flannel active on your training/sandbox system)${NC}"
    echo -e "${YELLOW}Exam Note:${NC} Your persistent lab cluster uses Flannel so existing labs stay intact. On exam day (or a blank Killercoda cluster), choose Calico ('tigera-operator.yaml' + 'custom-resources.yaml') because Flannel alone does NOT enforce NetworkPolicies."
else
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} No healthy CNI pods found. Check 'kubectl get pods -A'."
    return 1 2>/dev/null || exit 1
fi

# 4. Check CoreDNS pods are Running
echo -n "Checking CoreDNS pods in kube-system... "
COREDNS_BAD=$(kubectl get pods -n kube-system -l k8s-app=kube-dns --no-headers 2>/dev/null | awk '$3 != "Running" {print $1}')
if [ -z "$(kubectl get pods -n kube-system -l k8s-app=kube-dns --no-headers 2>/dev/null)" ] || [ -n "$COREDNS_BAD" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Check 'kubectl get pods -n kube-system'."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

echo -e "\n${GREEN}====================================================${NC}"
echo -e "${GREEN} SUCCESS: Question 8 CNI & Network Policy verified!${NC}"
echo -e "${GREEN}====================================================${NC}\n"

# Interactive Transition Prompt
read -p "Would you like to move to the next question? (y/n): " choice

case "$choice" in
  [yY][eE][sS]|[yY])
    cd "$HOME/CKA-PREP-2026" || { return 1 2>/dev/null || exit 1; }

    NEXT_QUESTION_DIR=$(find . -maxdepth 1 -type d -name "Question-9*" | sed 's|./||' | head -n 1)
    if [ -z "$NEXT_QUESTION_DIR" ]; then
        NEXT_QUESTION_DIR="Question-9"
    fi

    echo -e "\n${BLUE}Transitioning to $NEXT_QUESTION_DIR...${NC}"

    if [ -f "scripts/run-question.sh" ]; then
        echo -e "${GREEN}Executing: bash scripts/run-question.sh \"$NEXT_QUESTION_DIR\"${NC}\n"
        bash scripts/run-question.sh "$NEXT_QUESTION_DIR"

        if [ -d "$NEXT_QUESTION_DIR" ]; then
            cd "$NEXT_QUESTION_DIR" || { return 1 2>/dev/null || exit 1; }
            if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
                exec bash
            fi
        fi
    else
        echo -e "${RED}Error: 'scripts/run-question.sh' not found in $HOME/CKA-PREP-2026${NC}"
        return 1 2>/dev/null || exit 1
    fi
    ;;
  *)
    echo -e "\n${BLUE}Exiting validation. Great work on Question 8!${NC}"
    return 0 2>/dev/null || exit 0
    ;;
esac
