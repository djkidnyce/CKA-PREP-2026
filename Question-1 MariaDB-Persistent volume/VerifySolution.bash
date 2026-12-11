#!/bin/bash

# Formatting colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Starting MariaDB CKA Lab Verification ===${NC}\n"

# 1. Check Namespace
echo -n "Checking namespace 'mariadb'... "
if ! kubectl get ns mariadb &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Look at your namespace resources. Does the 'mariadb' namespace exist?"
    exit 1
fi
echo -e "${GREEN}OK${NC}"

# 2. Check PVC existence
echo -n "Checking PVC 'mariadb'... "
if ! kubectl get pvc mariadb -n mariadb &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Look at your 'pvc.yaml' and check 'kubectl get pvc -n mariadb'. Ensure the claim name matches exactly what the deployment expects."
    exit 1
fi
echo -e "${GREEN}OK${NC}"

# 3. Check PVC/PV Binding State
echo -n "Checking Volume Binding status... "
PVC_STATUS=$(kubectl get pvc mariadb -n mariadb -o jsonpath='{.status.phase}' 2>/dev/null)
if [ "$PVC_STATUS" != "Bound" ]; then
    echo -e "${RED}FAILED (Status: $PVC_STATUS)${NC}"
    echo -e "${YELLOW}Hint:${NC} Your PVC is failing to bind. Run 'kubectl describe pvc mariadb -n mariadb' and compare its attributes (like StorageClass, Capacity, or Access Modes) directly against 'kubectl describe pv mariadb-pv'."
    exit 1
fi
echo -e "${GREEN}OK (Bound)${NC}"

# 4. Check Deployment Existence
echo -n "Checking for MariaDB Deployment... "
DEPLOY_NAME=$(kubectl get deployments -n mariadb -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
if [ -z "$DEPLOY_NAME" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} No deployment found in the 'mariadb' namespace. Double-check if you applied your deployment YAML file successfully."
    exit 1
fi
echo -e "${GREEN}OK ($DEPLOY_NAME)${NC}"

# 5. Check Pod Scheduling & Container States
echo -n "Checking Pod operational health... "
POD_NAME=$(kubectl get pods -n mariadb -l app=$DEPLOY_NAME -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)

if [ -z "$POD_NAME" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} The deployment exists but hasn't created any pods. Inspect the deployment using 'kubectl describe deployment $DEPLOY_NAME -n mariadb' to check the ReplicaSet status."
    exit 1
fi

POD_PHASE=$(kubectl get pod $POD_NAME -n mariadb -o jsonpath='{.status.phase}')

# Check if stuck in Pending (Scheduling Issue)
if [ "$POD_PHASE" = "Pending" ]; then
    echo -e "${RED}FAILED (Pods Stuck Pending)${NC}"
    echo -e "${YELLOW}Hint:${NC} The cluster scheduler cannot find a place for this pod. Run 'kubectl describe pod $POD_NAME -n mariadb' and look specifically at the 'Events' section at the bottom to find out what constraint your node has."
    exit 1
fi

# Check if running but not Ready / Crashing
CONTAINER_READY=$(kubectl get pod $POD_NAME -n mariadb -o jsonpath='{.status.containerStatuses[0].ready}')
CONTAINER_STATE=$(kubectl get pod $POD_NAME -n mariadb -o jsonpath='{.status.containerStatuses[0].state.waiting.reason}' 2>/dev/null)

if [ "$CONTAINER_READY" != "true" ]; then
    echo -e "${RED}FAILED (Container Not Ready / $CONTAINER_STATE)${NC}"
    echo -e "${YELLOW}Hint:${NC} Your pod is scheduled, but the database engine inside the container keeps stopping. Run 'kubectl logs $POD_NAME -n mariadb' to read the application error stream and find out what initialization configuration it is missing."
    exit 1
fi

echo -e "${GREEN}OK (Running & Ready)${NC}"

echo -e "\n${GREEN}===========================================${NC}"
echo -e "${GREEN} SUCCESS: Everything looks correctly configured!${NC}"
echo -e "${GREEN}===========================================${NC}\n"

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
