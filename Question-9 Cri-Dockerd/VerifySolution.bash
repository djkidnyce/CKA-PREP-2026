#!/bin/bash

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo -e "${BLUE}=== Starting Question 9 Cri-Dockerd Verification ===${NC}"
echo -e "${BLUE}Checking directory: ${SCRIPT_DIR}${NC}\n"

# 1. Check cri-dockerd.deb exists in the Question-9 directory
echo -n "Checking './cri-dockerd.deb' exists in Question-9 directory... "
if [ ! -f "${SCRIPT_DIR}/cri-dockerd.deb" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Run 'bash ./LabSetUp.bash' to download cri-dockerd.deb into ${SCRIPT_DIR}."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 2. Check cri-dockerd package is installed via dpkg
echo -n "Checking 'cri-dockerd' dpkg installation... "
if ! dpkg -s cri-dockerd &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Install ./cri-dockerd.deb using 'sudo dpkg -i ./cri-dockerd.deb'."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 3. Check cri-docker.service is enabled and active
echo -n "Checking 'cri-docker.service' is enabled and active... "
if ! systemctl is-enabled cri-docker.service &>/dev/null || ! systemctl is-active cri-docker.service &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Enable and start the service with 'sudo systemctl enable --now cri-docker.service cri-docker.socket'."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK${NC}"

# 4. Check all 4 required sysctl runtime values
declare -A EXPECTED_SYSCTL=(
    ["net.bridge.bridge-nf-call-iptables"]="1"
    ["net.ipv6.conf.all.forwarding"]="1"
    ["net.ipv4.ip_forward"]="1"
    ["net.netfilter.nf_conntrack_max"]="131072"
)

for param in "${!EXPECTED_SYSCTL[@]}"; do
    echo -n "Checking sysctl ${param}... "
    ACTUAL=$(sysctl -n "$param" 2>/dev/null)
    if [ "$ACTUAL" != "${EXPECTED_SYSCTL[$param]}" ]; then
        echo -e "${RED}FAILED (got '${ACTUAL:-unset}', expected '${EXPECTED_SYSCTL[$param]}')${NC}"
        echo -e "${YELLOW}Hint:${NC} Ensure kernel modules (br_netfilter, nf_conntrack) are loaded and set '${param} = ${EXPECTED_SYSCTL[$param]}' in /etc/sysctl.d/99-cri-dockerd.conf, then run 'sudo sysctl --system'."
        return 1 2>/dev/null || exit 1
    fi
    echo -e "${GREEN}OK (${ACTUAL})${NC}"
done

# 5. Check sysctl settings are persisted under /etc/sysctl.d/ or /etc/sysctl.conf
echo -n "Checking sysctl persistence across reboots... "
PERSISTED_COUNT=0
for param in "${!EXPECTED_SYSCTL[@]}"; do
    if grep -rqE "^\s*${param}\s*=\s*${EXPECTED_SYSCTL[$param]}\b" /etc/sysctl.conf /etc/sysctl.d/ 2>/dev/null; then
        PERSISTED_COUNT=$((PERSISTED_COUNT + 1))
    fi
done

if [ "$PERSISTED_COUNT" -lt 4 ]; then
    echo -e "${RED}FAILED (${PERSISTED_COUNT}/4 persisted)${NC}"
    echo -e "${YELLOW}Hint:${NC} Persist all 4 parameters in /etc/sysctl.d/99-cri-dockerd.conf so they survive a reboot."
    return 1 2>/dev/null || exit 1
fi
echo -e "${GREEN}OK (4/4 persisted)${NC}"

echo -e "\n${GREEN}====================================================${NC}"
echo -e "${GREEN} SUCCESS: Question 9 Cri-Dockerd verified!${NC}"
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
