@echo off
setlocal enabledelayedexpansion

echo -------------------------------------------------------
echo Build and Push to Container Registry
echo -------------------------------------------------------

set PROJECT_NAME=employeeapi
set DOCKERFILE_PATH=Dockerfile

set /p IMAGE_TAG=Enter image tag [latest]: 
if "!IMAGE_TAG!"=="" set IMAGE_TAG=latest

echo Select registry type:
echo 1) AWS ECR
echo 2) Docker Hub
set /p REGISTRY_CHOICE=Choice [1-2]: 
if "!REGISTRY_CHOICE!"=="" set REGISTRY_CHOICE=1

if "!REGISTRY_CHOICE!"=="1" (
    set /p AWS_REGION=Enter AWS Region [us-east-1]: 
    if "!AWS_REGION!"=="" set AWS_REGION=us-east-1
    set /p AWS_ACCOUNT_ID=Enter AWS Account ID: 
    
    set IMAGE_NAME=!PROJECT_NAME!
    :: Simple lowercase conversion for Windows
    for %%i in (a b c d e f g h i j k l m n o p q r s t u v w x y z) do (
        set "IMAGE_NAME=!IMAGE_NAME:%%i=%%i!"
    )
    
    set REGISTRY_URL=!AWS_ACCOUNT_ID!.dkr.ecr.!AWS_REGION!.amazonaws.com
    set ECR_REPO=!IMAGE_NAME!
    set FULL_IMAGE_NAME=!REGISTRY_URL!/!ECR_REPO!:!IMAGE_TAG!

    echo Logging into Amazon ECR...
    aws ecr get-login-password --region !AWS_REGION! | docker login --username AWS --password-stdin !REGISTRY_URL!

    echo Ensuring ECR repository exists...
    aws ecr describe-repositories --repository-names !ECR_REPO! --region !AWS_REGION! >nul 2>&1
    if !ERRORLEVEL! neq 0 (
        aws ecr create-repository --repository-name !ECR_REPO! --region !AWS_REGION!
    )
) else (
    set /p DOCKER_USER=Enter Docker Hub username: 
    set IMAGE_NAME=!PROJECT_NAME!
    for %%i in (a b c d e f g h i j k l m n o p q r s t u v w x y z) do (
        set "IMAGE_NAME=!IMAGE_NAME:%%i=%%i!"
    )
    set FULL_IMAGE_NAME=!DOCKER_USER!/!IMAGE_NAME!:!IMAGE_TAG!
    
    echo Logging into Docker Hub...
    docker login
)

echo Building image using !DOCKERFILE_PATH!...
docker build -f !DOCKERFILE_PATH! -t !FULL_IMAGE_NAME! .

echo Pushing image to registry...
docker push !FULL_IMAGE_NAME!

echo -------------------------------------------------------
echo SUCCESS!
echo Full Image URI: !FULL_IMAGE_NAME!
echo Use this URI when running scripts\deploy-image.bat
echo -------------------------------------------------------
