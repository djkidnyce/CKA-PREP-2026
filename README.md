# CKA Practice (Simple Edition)

Straightforward CKA practice labs derived from the CKA-PREP playlist. Every question lives in its own folder with bash files for setup, questions, solutions, and verification:

- `LabSetUp.bash` — copy/paste into Killercoda (or any Kubernetes cluster) to prep the environment.
- `Questions.bash` — the scenario text plus the YouTube link for the walkthrough.
- `SolutionNotes.bash` — a step-by-step solution when you need a hint.
- `VerifySolution.bash` — checks your work step by step, gives targeted hints without spoiling the answer if something is off, and prompts you to move to the next question when ready.

## How to Use
1. Launch the CKA Killercoda playground or your own cluster.
2. Clone this repo inside the environment:
   ```bash
   git clone https://github.com/djkidnyce/CKA-PREP-2026.git
   cd ~/CKA-PREP-2026
   ```
3. Pick a folder under `Question-*`.
4. Run `bash scripts/run-question.sh "Question-1 MariaDB-Persistent volume"` to apply the setup and print the question text, or run `LabSetUp.bash` inside the question folder manually.
5. Work through the task, then consult `SolutionNotes.bash` if you need help.
6. Run `source VerifySolution.bash` from inside the question folder to validate your configuration. Using `source` (instead of `./VerifySolution.bash`) ensures that if you choose to advance to the next question, your active terminal session moves into the new question directory cleanly.

## Available Questions
| Question | Topic | Video |
|----------|-------|-------|
| Question-01 | Install Argo CD using Helm without CRDs | https://youtu.be/8GzJ-x9ffE0 |

More questions can be added by copying the template folder and dropping in the bash files from the original collection.

## Quick Setup Aliases

```bash
git clone https://github.com/djkidnyce/CKA-PREP-2026.git

alias k='kubectl'
alias kd='kubectl describe'
alias kp='kubectl get pods'
alias vs='source ./VerifySolution.bash'
alias q1='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-1 MariaDB-Persistent volume"'
alias q2='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-2 ArgoCD"'
alias q3='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-3 Sidecar"'
alias q4='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-4 Resource-Allocation"'
alias q5='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-5 HPA"'
alias q6='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-6 CRDs"'
alias q7='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-7 PriorityClass"'
alias q8='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-8 CNI & Network Policy"'
alias q9='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-9 Cri-Dockerd"'
alias q10='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-10 Taints-Tolerations"'
alias q11='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-11 Gateway-API"'
alias q12='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-12 Ingress"'
alias q13='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-13 Network-Policy"'
alias q14='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-14 Storage-Class"'
alias q15='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-15 Etcd-Fix"'
alias q16='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-16 NodePort"'
alias q17='cd ~/CKA-PREP-2026 && bash scripts/run-question.sh "Question-17 TLS-Config"'

echo 'export KUBE_EDITOR="vim -c \"set number paste tabstop=2 shiftwidth=2 expandtab\""' >> ~/.bashrc
source ~/.bashrc
```

This configuration addresses formatting issues when pasting YAML or manifests into Vim while setting up consistent 2-space tabbing for Kubernetes editing:

* **`paste`**: Prevents stair-stepping and unwanted auto-indentation when pasting multi-line manifests into Vim.
* **`number`**: Displays line numbers to help spot YAML indentation or syntax errors faster during edits.
* **`tabstop=2` & `shiftwidth=2`**: Sets tab width and indentation steps to 2 spaces, matching standard YAML formatting.
* **`expandtab`**: Converts `<Tab>` key presses into spaces so YAML files do not contain literal tab characters.

## Bonus Activity kube-system ports:
Get to know your ports with this matching exercise!
<https://puzzel.org/en/matching-pairs/play?p=-OpXPVHM2U8h1klt8Y-q>