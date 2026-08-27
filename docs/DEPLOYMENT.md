# Deployment Guide: employeeapi (OpenShift to AWS EKS)

## What changed in this migration
The application has been migrated from OpenShift to AWS EKS. The following changes were made to the deployment manifests:

- **Deployment**: `openshift/deployment.yaml` was updated to use standard Kubernetes `apps/v1` Deployment. OpenShift-specific annotations and `DeploymentConfig` patterns were removed.
- **Service**: `openshift/Service.yaml` was updated to a standard Kubernetes `ClusterIP` service.
- **Ingress**: `openshift/Ingress.yaml` replaces the OpenShift `Route`. It is configured with `spec.ingressClassName: alb` and `alb.ingress.kubernetes.io/target-type: ip` to work with the AWS Load Balancer Controller.
- **Image Reference**: The image reference in `openshift/deployment.yaml` now uses an ECR placeholder: `<AWS_ACCOUNT_ID>.dkr.ecr.<REGION>.amazonaws.com/employeeapi:latest`.

## Prerequisites
- AWS CLI installed and configured with appropriate IAM permissions.
- `kubectl` installed and configured.
- An AWS EKS cluster running.
- **AWS Load Balancer Controller** must be installed on the EKS cluster for the Ingress to be provisioned.

## Build and Push
The application uses the existing `Dockerfile` at the root of the repository.

1. Run the build script:
   - Linux/macOS: `./scripts/build-push.sh`
   - Windows: `scripts\build-push.bat`
2. Follow the prompts to select your registry (AWS ECR or Docker Hub) and provide the necessary credentials.
3. The script will build the image and push it to the registry. Note the final **Image URI** provided at the end of the script.

## Deployment Walkthrough
1. Run the deployment script:
   - Linux/macOS: `./scripts/deploy-image.sh`
   - Windows: `scripts\deploy-image.bat`
2. Provide the AWS region, EKS cluster name, and the **Image URI** obtained from the build step.
3. The script will:
   - Update the `openshift/deployment.yaml` with the actual image URI.
   - Apply the manifests in the following order:
     1. `openshift/deployment.yaml`
     2. `openshift/Service.yaml`
     3. `openshift/Ingress.yaml`
   - Wait for the rollout to complete.
   - Verify the pods, service, and ingress.

## EKS vs OpenShift: Key Differences
- **Routes vs Ingress**: OpenShift `Routes` are replaced by Kubernetes `Ingress` resources. We use the AWS Load Balancer Controller (ALB) to handle external traffic.
- **DeploymentConfigs vs Deployments**: OpenShift `DeploymentConfigs` are replaced by standard Kubernetes `Deployments`.
- **ImageStreams vs ECR**: OpenShift `ImageStreams` are replaced by direct references to Amazon ECR images.
- **In-cluster Builds**: EKS does not support OpenShift's S2I (Source-to-Image) builds. Images must be built externally (e.g., via the provided scripts) and pushed to ECR.
- **Security**: OpenShift `SecurityContextConstraints` (SCCs) are replaced by Kubernetes Pod Security Admission (PSA) labels on the namespace.

## Troubleshooting
- **InvalidImageName**: Ensure the Image URI provided to `deploy-image.sh` is a full, valid URI (e.g., `123456789012.dkr.ecr.us-east-1.amazonaws.com/employeeapi:latest`).
- **Ingress ADDRESS is empty**: This usually means the AWS Load Balancer Controller is not installed or is misconfigured. Check the controller logs.
- **Pods rejected by Pod Security Admission**: Ensure the target namespace has the correct labels (e.g., `pod-security.kubernetes.io/enforce: baseline`).
- **"no matches for kind"**: If you see this error, it means some OpenShift-specific manifests (like `Route` or `DeploymentConfig`) are still being applied. Ensure you are using the migrated manifests in the `openshift/` directory.

## Rollback and Scaling
- **Rollback**: `kubectl rollout undo deployment/employeeapi`
- **Scaling**: `kubectl scale deployment/employeeapi --replicas=3`
