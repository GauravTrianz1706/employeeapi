#!/bin/bash
set -e
set -o pipefail

echo "-------------------------------------------------------"
echo "Deploy Script for employeeapi to AWS EKS"
echo "-------------------------------------------------------"

# Prompt for EKS details
read -p "Enter AWS Region [us-east-1]: " AWS_REGION
AWS_REGION=${AWS_REGION:-us-east-1}

read -p "Enter EKS Cluster Name: " CLUSTER_NAME
if [ -z "$CLUSTER_NAME" ]; then
    echo "Cluster name is required."
    exit 1
fi

read -p "Enter Full Image URI (e.g. <account>.dkr.ecr.<region>.amazonaws.com/employeeapi:latest): " IMAGE_URI
if [ -z "$IMAGE_URI" ]; then
    echo "Image URI is required."
    exit 1
fi

echo "Configuring kubectl for EKS cluster $CLUSTER_NAME..."
aws eks update-kubeconfig --region "$AWS_REGION" --name "$CLUSTER_NAME"

echo "Verifying cluster connectivity..."
kubectl cluster-info

# Define manifest paths
# We use the migrated manifests in the openshift/ directory
MANIFEST_NS="openshift/deployment.yaml" # Note: No separate namespace file found, using deployment.yaml
MANIFEST_DEPLOY="openshift/deployment.yaml"
MANIFEST_SVC="openshift/Service.yaml"
MANIFEST_ING="openshift/Ingress.yaml"

# The deployment.yaml contains the image placeholder <AWS_ACCOUNT_ID>.dkr.ecr.<REGION>.amazonaws.com/employeeapi:latest
# We substitute it with the provided IMAGE_URI

echo "Updating image in manifests..."
sed -i 's|<AWS_ACCOUNT_ID>.dkr.ecr.<REGION>.amazonaws.com/employeeapi:latest|'$IMAGE_URI'|g' "$MANIFEST_DEPLOY"

echo "Applying manifests to EKS..."
# Apply in order: Deployment -> Service -> Ingress
# (Namespace is not explicitly provided in a separate file, assuming it's handled or using default)
kubectl apply -f "$MANIFEST_DEPLOY"
kubectl apply -f "$MANIFEST_SVC"
kubectl apply -f "$MANIFEST_ING"

echo "Waiting for rollout..."
kubectl rollout status deployment/employeeapi

echo "Verifying deployment..."
kubectl get pods -l app=employeeapi
kubectl get svc employeeapi
kubectl get ingress employeeapi

echo ""
echo "-------------------------------------------------------"
echo "DEPLOYMENT COMPLETE"
echo "Check the Ingress ADDRESS to find your application URL."
echo "-------------------------------------------------------"
echo "Rollback instructions: kubectl rollout undo deployment/employeeapi"
