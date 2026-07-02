#!/bin/bash

# Formatting colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

TARGET_FILE="./argocd-helm.yaml"

echo -e "${BLUE}=== Starting ArgoCD Helm CKA Lab Verification ===${NC}"
echo -e "${BLUE}Checking directory: $(pwd)${NC}\n"

# 1. Check Namespace
echo -n "Checking namespace 'argocd'... "
if ! kubectl get ns argocd &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Look at your cluster namespaces ('kubectl get ns'). Did you create the exact namespace requested in the prompt?"
    exit 1
fi
echo -e "${GREEN}OK${NC}"

# 2. Check Helm Repo
echo -n "Checking Helm repository registration... "
if ! helm repo list 2>/dev/null | grep -q "https://argoproj.github.io/argo-helm"; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Run 'helm repo list'. Ensure the official Argo project URL is added and matches the explicit naming requested in step 1."
    exit 1
fi
echo -e "${GREEN}OK${NC}"

# 3. Check Local Output File Path Existence
echo -n "Checking for output manifest at $TARGET_FILE... "
if [ ! -f "$TARGET_FILE" ]; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} The script can't find the file in your current folder. Run 'ls' to check if you named it exactly 'argocd-helm.yaml'."
    exit 1
fi
echo -e "${GREEN}OK${NC}"

# 4. Validate YAML Syntax/Schema Structure
echo -n "Validating YAML structure of $TARGET_FILE... "
if ! python3 -c "import yaml; list(yaml.safe_load_all(open('$TARGET_FILE')))" &>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} The contents of '$TARGET_FILE' are structurally broken YAML. Ensure you redirected the 'helm template' output and not regular text."
    exit 1
fi
echo -e "${GREEN}OK${NC}"

# 5. Check Manifest Authenticity (Contains Argo CD core components)
echo -n "Verifying manifest structure... "
if ! grep -q "argocd-server" "$TARGET_FILE" 2>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Your manifest file appears missing critical components. Look closely at your 'helm template' command arguments and make sure it is evaluating the chart correctly."
    exit 1
fi
echo -e "${GREEN}OK${NC}"

# 6. Check Chart Version 
echo -n "Verifying ArgoCD Chart version (7.7.3)... "
if ! grep -q "argo-cd-7.7.3" "$TARGET_FILE" 2>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Look inside '$TARGET_FILE' for the chart metadata or version tracking flags. Did you pin the Helm rendering context exactly to version 7.7.3?"
    exit 1
fi
echo -e "${GREEN}OK${NC}"

# 7. Check that CRDs are explicitly excluded
echo -n "Verifying CRDs are excluded from the manifest... "
if grep -q "kind: CustomResourceDefinition" "$TARGET_FILE" 2>/dev/null; then
    echo -e "${RED}FAILED${NC}"
    echo -e "${YELLOW}Hint:${NC} Look through your template output or your command parameters. You need to configure Helm template values or command-line parameters to omit the installation templates of CRD kinds."
    exit 1
fi
echo -e "${GREEN}OK${NC}"

echo -e "\n${GREEN}===========================================${NC}"
echo -e "${GREEN} SUCCESS: ArgoCD Manifest verified successfully!${NC}"
echo -e "${GREEN}===========================================${NC}\n"

# Interactive Transition Prompt
read -p "Would you like to move to the next question? (y/n): " choice

case "$choice" in 
  [yY][eE][sS]|[yY]) 
    cd "$HOME/CKA-PREP-2026" || exit 1
    
    # Dynamically detect whatever your Question-3 folder is named
    NEXT_QUESTION_DIR=$(find . -maxdepth 1 -type d -name "Question-3*" | sed 's|./||' | head -n 1)
    
    if [ -z "$NEXT_QUESTION_DIR" ]; then
        NEXT_QUESTION_DIR="Question-3"
    fi

    echo -e "\n${BLUE}Transitioning to $NEXT_QUESTION_DIR...${NC}"
    
    if [ -f "scripts/run-question.sh" ]; then
        echo -e "${GREEN}Executing: bash scripts/run-question.sh \"$NEXT_QUESTION_DIR\"${NC}\n"
        bash scripts/run-question.sh "$NEXT_QUESTION_DIR"
        
        # Shift the active terminal directory to the next question's lab space
        if [ -d "$NEXT_QUESTION_DIR" ]; then
            cd "$NEXT_QUESTION_DIR" || exit 1
        fi
    else
        echo -e "${RED}Error: 'scripts/run-question.sh' not found in $HOME/CKA-PREP-2026${NC}"
        exit 1
    fi
    ;;
  *)
    echo -e "\n${BLUE}Exiting validation. Excellent work mastering ArgoCD Helm configs!${NC}"
    exit 0
    ;;
esac