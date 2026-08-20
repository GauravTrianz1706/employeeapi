# Deployment Guide: Employee API on AWS EKS

This guide describes how to deploy the Employee API application to an AWS EKS cluster. This application has been migrated from OpenShift to AWS EKS.

## What changed in this migration

The following OpenShift-specific resources were replaced with EKS-compatible Kubernetes manifests:

| OpenShift Resource | EKS Resource | File Path |
| :--- | :--- | :--- |
| DeploymentConfig / Deployment | Deployment | `openshift/deployment.yaml` |
| Service | Service | `openshift/Service.yaml` |
| Route | Ingress | `openshift/ingress.yaml` |

**Key Changes:**
- **Ingress**: The OpenShift Route was replaced by a Kubernetes Ingress using the AWS Load Balancer Controller (`ingressClassName: alb`).
- **Image Reference**: The image reference now uses the Amazon ECR format instead of OpenShift ImageStreams.
- **API Versions**: All manifests use standard `apps/v1` and `networking.k8s.io/v1` APIs.

## Prerequisites

- **AWS CLI** installed and configured with appropriate IAM permissions.
- **kubectl** installed and configured.
- **Docker** installed and running.
- **AWS Load Balancer Controller** must be installed on the target EKS cluster to provision the Application Load Balancer (ALB) for the Ingress.

## Build and Push

The application is containerized using the existing `Dockerfile` located at the repository root.

1. Run the build script:
   - Linux/macOS: `./scripts/build-push.sh`
   - Windows: `scripts\build-push.bat`
2. Follow the interactive prompts to select your registry (AWS ECR or Docker Hub) and provide the necessary credentials.
3. The script will build the image and push it to the registry.
4. **Note the Full Image URI** printed at the end of the script. You will need this for the deployment step.

## Deployment Walkthrough

1. Run the deployment script:
   - Linux/macOS: `./scripts/deploy-image.sh`
   - Windows: `scripts\deploy-image.bat`
2. Provide the following information when prompted:
   - **AWS Region**: e.g., `us-east-1`
   - **EKS Cluster Name**: The name of your target EKS cluster.
   - **Full Image URI**: The URI obtained from the build-push script (e.g., `<account-id>.dkr.ecr.<region>.amazonaws.com/employeeapi:latest`).
3. The script will:
   - Update your `kubeconfig` to point to the EKS cluster.
   - Substitute the image placeholder in `openshift/deployment.yaml` with your actual image URI.
   - Apply the manifests in the following order:
     1. `openshift/deployment.yaml`
     2. `openshift/Service.yaml`
     3. `openshift/ingress.yaml`
   - Wait for the deployment to complete.
4. Once complete, run `kubectl get ingress employeeapi` to find the external DNS name of your application.

## EKS vs OpenShift: Key Differences for Teams

- **No Routes**: EKS uses Ingress resources. We use the AWS Load Balancer Controller to create an ALB.
- **No DeploymentConfigs**: We use standard Kubernetes `Deployment` resources.
- **No ImageStreams**: Images are pulled directly from ECR or Docker Hub.
- **No In-Cluster Builds**: Images must be built and pushed to a registry before deployment.
- **Ingress Class**: The `spec.ingressClassName: alb` is critical; without it, the ALB will not be provisioned.
- **Pod Security**: EKS uses Pod Security Admission (PSA) instead of OpenShift's Security Context Constraints (SCCs).

## Troubleshooting

- **InvalidImageName**: Ensure the Full Image URI provided to the deploy script is correct and that the EKS cluster has permissions to pull from the ECR repository.
- **Ingress ADDRESS is empty**: This usually means the AWS Load Balancer Controller is not installed or is misconfigured. Check the controller logs.
- **Pods rejected by Pod Security Admission**: Check the namespace labels to ensure they match the required PSA level (e.g., `pod-security.kubernetes.io/enforce: baseline`).
- **"no matches for kind"**: If you see this error, it means a leftover OpenShift-specific manifest (like a Route or DeploymentConfig) is being applied. Ensure only the migrated manifests are used.

## Rollback and Scaling

- **Rollback**: `kubectl rollout undo deployment/employeeapi`
- **Scaling**: `kubectl scale deployment/employeeapi --replicas=3`

## Java/JVM Configuration

The application runs on Java 17. JVM memory limits are managed via the `resources` section in `openshift/deployment.yaml`.
