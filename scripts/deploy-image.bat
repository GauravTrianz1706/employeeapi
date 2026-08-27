@echo off
setlocal enabledelayedexpansion

echo -------------------------------------------------------
echo Deploy Script for employeeapi to AWS EKS
echo -------------------------------------------------------

set /p AWS_REGION="Enter AWS Region [us-east-1]: "
if "!AWS_REGION!"=="" set "AWS_REGION=us-east-1"

set /p CLUSTER_NAME="Enter EKS Cluster Name: "
if "!CLUSTER_NAME!"=="" (
    echo Cluster name is required.
    exit /b 1
)

set /p IMAGE_URI="Enter Full Image URI (e.g. ^<account^>.dkr.ecr.^<region^>.amazonaws.com/employeeapi:latest): "
if "!IMAGE_URI!"=="" (
    echo Image URI is required.
    exit /b 1
)

echo Configuring kubectl for EKS cluster !CLUSTER_NAME!...
aws eks update-kubeconfig --region !AWS_REGION! --name !CLUSTER_NAME!

echo Verifying cluster connectivity...
kubectl cluster-info

set "MANIFEST_DEPLOY=openshift\deployment.yaml"
set "MANIFEST_SVC=openshift\Service.yaml"
set "MANIFEST_ING=openshift\Ingress.yaml"

echo Updating image in manifests...
:: Using powershell for sed-like replacement on Windows
powershell -Command "(Get-Content '!MANIFEST_DEPLOY!') -replace '<AWS_ACCOUNT_ID>.dkr.ecr.<REGION>.amazonaws.com/employeeapi:latest', '!IMAGE_URI!' | Set-Content '!MANIFEST_DEPLOY!'"

echo Applying manifests to EKS...
kubectl apply -f "!MANIFEST_DEPLOY!"
kubectl apply -f "!MANIFEST_SVC!"
kubectl apply -f "!MANIFEST_ING!"

echo Waiting for rollout...
kubectl rollout status deployment/employeeapi

echo Verifying deployment...
kubectl get pods -l app=employeeapi
kubectl get svc employeeapi
kubectl get ingress employeeapi

echo.
echo -------------------------------------------------------
echo DEPLOYMENT COMPLETE
echo Check the Ingress ADDRESS to find your application URL.
echo -------------------------------------------------------
echo Rollback instructions: kubectl rollout undo deployment/employeeapi
