#!/bin/bash

# Question 14: StorageClass

# Task:
#   1. Create a new StorageClass named 'local-storage':
#      - Provisioner: rancher.io/local-path
#      - volumeBindingMode: WaitForFirstConsumer
#      - Do NOT set it as the default StorageClass upon initial creation.
#
#   2. Patch 'local-storage' to mark it as the default StorageClass.
#
#   3. Ensure 'local-storage' is the ONLY default StorageClass in the cluster.
#      (If another StorageClass is currently marked default, remove its default annotation.)
#
# Constraints:
#   - Do not modify any existing Deployments or PersistentVolumeClaims.

# Video Link - https://youtu.be/di7X7OHn2fc
