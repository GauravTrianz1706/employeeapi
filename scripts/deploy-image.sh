#!/bin/bash
set -e
set -o pipefail

echo "-------------------------------------------------------"
echo "Deploy to AWS EKS"
echo "-------------------------------------------------------"

# Prompt for EKS details
read -p "Enter AWS Region [us-east-1]: " AWS_REGION
AWS_REGION=${AWS_REGION:-us-east-1}
read -p "Enter EKS Cluster Name: " CLUSTER_NAME
read -p "Enter Full Image URI: " IMAGE_URI

if [ -z "$CLUSTER_NAME" ] || [ -z "$IMAGE_URI" ]; then
    echo "Error: Cluster name and Image URI are required."
    exit 1
fi

# Configure kubectl
echo "Updating kubeconfig..."
aws eks update-kubeconfig --region "$AWS_REGION" --name "$CLUSTER_NAME"

echo "Verifying cluster connectivity..."
kubectl cluster-info

# Define manifest paths
# We use the migrated files in the openshift/ directory as they are now EKS-compatible
MANIFESTS=(
    "openshift/deployment.yaml"
    "openshift/Service.yaml"
    "openshift/ingress.yaml"
)

# Substitute image placeholder in manifests
echo "Updating image URI in manifests..."
for manifest in "${MANIFESTS[@]}"; do
    if [ -f "$manifest" ]; then
        # The migrated manifest uses <AWS_ACCOUNT_ID>.dkr.ecr.<REGION>.amazonaws.com/employeeapi:latest
        # We use a pipe delimiter for sed to avoid issues with slashes in the URI
        sed -i 's|<AWS_ACCOUNT_ID>.dkr.ecr.<REGION>.amazonaws.com/employeeapi:latest|'$IMAGE_URI'|g' "$manifest"
    else
        echo "Warning: Manifest $manifest not found."
    fi
done

# Apply manifests in order
echo "Applying manifests..."
# Namespace is not explicitly provided in a separate file, but we'll assume 'default' or user can specify
# If a namespace file existed, it would be first.
kubectl apply -f openshift/deployment.yaml
kubectl apply -f openshift/Service.yaml
kubectl apply -f openshift/ingress.yaml

# Wait for rollout
echo "Waiting for deployment rollout..."
kubectl rollout status deployment/employeeapi

# Verify
echo "Verifying resources..."
kubectl get pods -l app=employeeapi
kubectl get svc employeeapi
kubectl get ingress employeeapi

echo "-------------------------------------------------------"
echo "DEPLOYMENT COMPLETE"
echo "Check the ADDRESS column of the ingress to find your application URL."
echo "-------------------------------------------------------"
echo "Rollback instructions: kubectl rollout undo deployment/employeeapi"
