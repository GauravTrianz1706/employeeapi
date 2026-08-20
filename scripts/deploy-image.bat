@echo off
setlocal enabledelayedexpansion

echo -------------------------------------------------------
echo Deploy to AWS EKS
echo -------------------------------------------------------

set /p AWS_REGION=Enter AWS Region [us-east-1]: 
if "!AWS_REGION!"=="" set AWS_REGION=us-east-1
set /p CLUSTER_NAME=Enter EKS Cluster Name: 
set /p IMAGE_URI=Enter Full Image URI: 

if "!CLUSTER_NAME!"=="" (
    echo Error: Cluster name is required.
    exit /b 1
)
if "!IMAGE_URI!"=="" (
    echo Error: Image URI is required.
    exit /b 1
)

echo Updating kubeconfig...
aws eks update-kubeconfig --region !AWS_REGION! --name !CLUSTER_NAME!

echo Verifying cluster connectivity...
kubectl cluster-info

echo Updating image URI in manifests...
:: Using a temporary file for sed-like replacement on Windows if sed is not available, 
:: but usually, in these environments, we assume a bash-like tool or we use a simple replacement.
:: For consistency with .sh, we'll use a PowerShell command to replace the string.
powershell -Command "(Get-Content openshift\deployment.yaml) -replace '<AWS_ACCOUNT_ID>.dkr.ecr.<REGION>.amazonaws.com/employeeapi:latest', '!IMAGE_URI!' | Set-Content openshift\deployment.yaml"

echo Applying manifests...
kubectl apply -f openshift\deployment.yaml
kubectl apply -f openshift\Service.yaml
kubectl apply -f openshift\ingress.yaml

echo Waiting for deployment rollout...
kubectl rollout status deployment/employeeapi

echo Verifying resources...
kubectl get pods -l app=employeeapi
kubectl get svc employeeapi
kubectl get ingress employeeapi

echo -------------------------------------------------------
echo DEPLOYMENT COMPLETE
echo Check the ADDRESS column of the ingress to find your application URL.
echo -------------------------------------------------------
echo Rollback instructions: kubectl rollout undo deployment/employeeapi
