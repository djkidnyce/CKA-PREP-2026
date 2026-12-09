#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}=== Starting Question 10 Taints & Tolerances Verification ===${NC}"
echo -e "${BLUE}Checking directory: $(pwd)${NC}\n"

kubeNode=$(kubectl get nodes | awk 'NR>1,$0=$1')

if [ -z "$kubeNode" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Could not detect node name via 'kubectl get nodes'."
    return 1 2>/dev/null || exit 1
fi

# 1. Check node taint 'PERMISSION=granted:NoSchedule' on $kubeNode
echo -n "Checking node '${kubeNode}' has taint 'PERMISSION=granted:NoSchedule'... "
NODE_TAINTS=$(kubectl get node "$kubeNode" -o jsonpath='{range .spec.taints[*]}{.key}={.value}:{.effect}{";"}{end}' 2>/dev/null)

if ! echo "$NODE_TAINTS" | grep -q "PERMISSION=granted:NoSchedule"; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Node '${kubeNode}' does not have taint 'PERMISSION=granted:NoSchedule'. Apply it with: kubectl taint nodes ${kubeNode} PERMISSION=granted:NoSchedule"
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (Node: ${kubeNode})${NC}"

# 2. Check Pod 'nginx' exists and is Running
echo -n "Checking Pod 'nginx' exists and is Running... "
POD_PHASE=$(kubectl get pod nginx -o jsonpath='{.status.phase}' 2>/dev/null)
if [ -z "$POD_PHASE" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Pod 'nginx' not found in default namespace. Apply your pod manifest with 'kubectl apply -f pod.yaml'."
    return 1 2>/dev/null || exit 1
fi

if [ "$POD_PHASE" != "Running" ]; then
    echo -e "${RED}FAILED (Status: ${POD_PHASE})${NC}"
    echo -e "${YELLOW}Hint:${NC} Check 'kubectl describe pod nginx' for scheduling or image pull errors."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 3. Check Pod image is 'nginx'
echo -n "Checking Pod 'nginx' uses image 'nginx'... "
POD_IMAGE=$(kubectl get pod nginx -o jsonpath='{.spec.containers[0].image}' 2>/dev/null)
if [[ "$POD_IMAGE" != nginx* ]]; then
    echo -e "${RED}FAILED (got '${POD_IMAGE}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Set container image to 'nginx'."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (${POD_IMAGE})${NC}"

# 4. Check Pod has matching toleration (key=PERMISSION, value=granted, effect=NoSchedule)
echo -n "Checking Pod 'nginx' toleration... "
TOLERATIONS=$(kubectl get pod nginx -o jsonpath='{range .spec.tolerations[*]}{.key}={.value}:{.operator}:{.effect}{";"}{end}' 2>/dev/null)
if ! echo "$TOLERATIONS" | grep -qE "PERMISSION=granted:(Equal|):NoSchedule"; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Ensure spec.tolerations includes key=PERMISSION, operator=Equal, value=granted, effect=NoSchedule."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 5. Check Pod is scheduled onto $kubeNode
echo -n "Checking Pod 'nginx' is scheduled on '${kubeNode}'... "
SCHEDULED_NODE=$(kubectl get pod nginx -o jsonpath='{.spec.nodeName}' 2>/dev/null)
if [ "$SCHEDULED_NODE" != "$kubeNode" ]; then
    echo -e "${RED}FAILED (scheduled on '${SCHEDULED_NODE:-none}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Pod must run on tainted node '${kubeNode}'."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (${SCHEDULED_NODE})${NC}"

echo -e "\n${GREEN}====================================================${NC}"
echo -e "${GREEN} SUCCESS: Question 10 Taints & Tolerances verified!${NC}"
echo -e "${GREEN}====================================================${NC}\n"

echo -e "${YELLOW}Note:${NC} Leaving 'PERMISSION=granted:NoSchedule' on '${kubeNode}' will block new un-tolerated pods in subsequent questions."

# Interactive Transition Prompt (auto-cleans taint & test pods when advancing)
read -p "Would you like to clean up the taint/pods and move to the next question? (y/n): " choice

case "$choice" in
  [yY][eE][sS]|[yY])
    echo -e "\n${BLUE}Cleaning up taint and test pods on '${kubeNode}'...${NC}"
    kubectl taint nodes "$kubeNode" PERMISSION=granted:NoSchedule- 2>/dev/null
    kubectl delete pod nginx nginx-fail --ignore-not-found
    echo -e "${GREEN}Cluster cleanup complete.${NC}"

    cd "$HOME/CKA-PREP-2026" || { return 1 2>/dev/null || exit 1; }

    NEXT_QUESTION_DIR=$(find . -maxdepth 1 -type d -name "Question-11*" | sed 's|./||' | head -n 1)
    if [ -z "$NEXT_QUESTION_DIR" ]; then
        NEXT_QUESTION_DIR="Question-11"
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
    read -p "Do you still want to remove the taint and test pods now so future labs aren't affected? (y/n): " cleanup_only
    if [[ "$cleanup_only" =~ ^([yY][eE][sS]|[yY])$ ]]; then
        kubectl taint nodes "$kubeNode" PERMISSION=granted:NoSchedule- 2>/dev/null
        kubectl delete pod nginx nginx-fail --ignore-not-found
        echo -e "${GREEN}Taint and test pods removed.${NC}"
    fi
    echo -e "\n${BLUE}Exiting validation. Great work on Question 10!${NC}"
    return 0 2>/dev/null || exit 0
    ;;
esac
