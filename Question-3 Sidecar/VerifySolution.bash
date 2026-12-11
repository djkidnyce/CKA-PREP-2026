#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$HOME/CKA-PREP-2026"

echo -e "${BLUE}=== Starting Question 3 Sidecar Container Verification ===${NC}"
echo -e "${BLUE}Checking directory: ${SCRIPT_DIR}${NC}\n"

# 1. Check Deployment 'wordpress' exists
echo -n "Checking Deployment 'wordpress' exists... "
if ! kubectl get deployment wordpress &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Deployment 'wordpress' was not found in the default namespace."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 2. Detect the shared emptyDir volume name defined on Deployment 'wordpress'
echo -n "Checking shared emptyDir volume on Deployment 'wordpress'... "
VOL_NAME=$(kubectl get deployment wordpress -o jsonpath='{range .spec.template.spec.volumes[*]}{.name}{"\t"}{.emptyDir}{"\n"}{end}' 2>/dev/null | awk '$2 != "" {print $1; exit}')

if [ -z "$VOL_NAME" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Add an emptyDir volume (e.g., name: logs, emptyDir: {}) under spec.template.spec.volumes."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (Volume name: '${VOL_NAME}')${NC}"

# 3. Check container 'wordpress' mounts that exact volume name at '/var/log'
echo -n "Checking container 'wordpress' mounts '${VOL_NAME}' at '/var/log'... "
WP_MOUNT=$(kubectl get deployment wordpress -o jsonpath='{range .spec.template.spec.containers[?(@.name=="wordpress")].volumeMounts[*]}{.name}:{.mountPath}{";"}{end}' 2>/dev/null)
if ! echo "$WP_MOUNT" | grep -q "${VOL_NAME}:/var/log"; then
    echo -e "${RED}FAILED (found: '${WP_MOUNT:-none}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Mount volume '${VOL_NAME}' at '/var/log' inside the 'wordpress' container so all 3 volume names match."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 4. Check 'sidecar' in initContainers (native sidecar) OR containers (standard sidecar)
echo -n "Checking 'sidecar' mounts '${VOL_NAME}' at '/var/log' and runs tail... "
SIDECAR_SCOPE=""
SIDECAR_IMAGE=$(kubectl get deployment wordpress -o jsonpath='{.spec.template.spec.initContainers[?(@.name=="sidecar")].image}' 2>/dev/null)
if [ -n "$SIDECAR_IMAGE" ]; then
    SIDECAR_SCOPE="initContainers"
else
    SIDECAR_IMAGE=$(kubectl get deployment wordpress -o jsonpath='{.spec.template.spec.containers[?(@.name=="sidecar")].image}' 2>/dev/null)
    if [ -n "$SIDECAR_IMAGE" ]; then
        SIDECAR_SCOPE="containers"
    fi
fi

if [ -z "$SIDECAR_SCOPE" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Container named 'sidecar' not found in initContainers or containers of Deployment 'wordpress'."
    return 1 2>/dev/null || exit 1
fi

SIDECAR_CMD=$(kubectl get deployment wordpress -o jsonpath="{.spec.template.spec.${SIDECAR_SCOPE}[?(@.name==\"sidecar\")].command[*]}" 2>/dev/null)
SIDECAR_ARGS=$(kubectl get deployment wordpress -o jsonpath="{.spec.template.spec.${SIDECAR_SCOPE}[?(@.name==\"sidecar\")].args[*]}" 2>/dev/null)
SIDECAR_MOUNT=$(kubectl get deployment wordpress -o jsonpath="{range .spec.template.spec.${SIDECAR_SCOPE}[?(@.name==\"sidecar\")].volumeMounts[*]}{.name}:{.mountPath}{\";\"}{end}" 2>/dev/null)

if ! echo "$SIDECAR_MOUNT" | grep -q "${VOL_NAME}:/var/log"; then
    echo -e "${RED}FAILED (found: '${SIDECAR_MOUNT:-none}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Mount volume '${VOL_NAME}' at '/var/log' inside 'sidecar' so all 3 volume names match."
    return 1 2>/dev/null || exit 1
fi

if ! echo "${SIDECAR_CMD} ${SIDECAR_ARGS}" | grep -qE "tail -[fF] /var/log/wordpress\.log"; then
    echo -e "${RED}FAILED (command/args: '${SIDECAR_CMD} ${SIDECAR_ARGS}')${NC}"
    echo -e "${YELLOW}Hint:${NC} Set sidecar command to tail -f or tail -F /var/log/wordpress.log"
    return 1 2>/dev/null || exit 1
fi

if [ "$SIDECAR_SCOPE" == "initContainers" ]; then
    RESTART_POLICY=$(kubectl get deployment wordpress -o jsonpath='{.spec.template.spec.initContainers[?(@.name=="sidecar")].restartPolicy}' 2>/dev/null)
    if [ "$RESTART_POLICY" != "Always" ]; then
        echo -e "${RED}FAILED (initContainer missing restartPolicy: Always)${NC}"
        echo -e "${YELLOW}Hint:${NC} Native sidecars under initContainers require 'restartPolicy: Always'."
        return 1 2>/dev/null || exit 1
    fi
fi
echo -e "${GREEN}OK (${SIDECAR_IMAGE} in ${SIDECAR_SCOPE}, volume '${VOL_NAME}' matched across all 3)${NC}"

# 5. Check all wordpress pods are 2/2 Ready and Running
EXPECTED_READY="2/2"
echo -n "Checking all 'wordpress' pods are ${EXPECTED_READY} Running... "
READY_REPLICAS=$(kubectl get deployment wordpress -o jsonpath='{.status.readyReplicas}' 2>/dev/null)
DESIRED_REPLICAS=$(kubectl get deployment wordpress -o jsonpath='{.spec.replicas}' 2>/dev/null)
UNHEALTHY_PODS=$(kubectl get pods -l app=wordpress --no-headers 2>/dev/null | awk -v expected="$EXPECTED_READY" '$2 != expected || $3 != "Running" {print $1}')

if [ -z "$READY_REPLICAS" ] || [ "$READY_REPLICAS" != "$DESIRED_REPLICAS" ] || [ -n "$UNHEALTHY_PODS" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Wait for rollout to finish ('kubectl rollout status deployment wordpress') and verify all pods show ${EXPECTED_READY} Running."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (${READY_REPLICAS}/${DESIRED_REPLICAS} pods at ${EXPECTED_READY} Running)${NC}"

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
