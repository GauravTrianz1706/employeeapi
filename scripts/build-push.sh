#!/bin/bash
set -e

echo "-------------------------------------------------------"
echo "Build and Push to Container Registry"
echo "-------------------------------------------------------"

# Project configuration
PROJECT_NAME="employeeapi"
DOCKERFILE_PATH="Dockerfile"

# Prompt for image tag
read -p "Enter image tag [latest]: " IMAGE_TAG
IMAGE_TAG=${IMAGE_TAG:-latest}

# Registry selection
echo "Select registry type:"
echo "1) AWS ECR"
echo "2) Docker Hub"
read -p "Choice [1-2]: " REGISTRY_CHOICE
REGISTRY_CHOICE=${REGISTRY_CHOICE:-1}

if [ "$REGISTRY_CHOICE" == "1" ]; then
    read -p "Enter AWS Region [us-east-1]: " AWS_REGION
    AWS_REGION=${AWS_REGION:-us-east-1}
    read -p "Enter AWS Account ID: " AWS_ACCOUNT_ID
    
    # Sanitize image name
    IMAGE_NAME=$(echo "$PROJECT_NAME" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' '-' | sed 's/^-*//;s/-*$//')
    REGISTRY_URL="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
    ECR_REPO="$IMAGE_NAME"
    FULL_IMAGE_NAME="${REGISTRY_URL}/${ECR_REPO}:${IMAGE_TAG}"

    echo "Logging into Amazon ECR..."
    aws ecr get-login-password --region "$AWS_REGION" | docker login --username AWS --password-stdin "$REGISTRY_URL"

    echo "Ensuring ECR repository exists..."
    aws ecr describe-repositories --repository-names "$ECR_REPO" --region "$AWS_REGION" >/dev/null 2>&1 || \
    aws ecr create-repository --repository-name "$ECR_REPO" --region "$AWS_REGION"

else
    read -p "Enter Docker Hub username: " DOCKER_USER
    IMAGE_NAME=$(echo "$PROJECT_NAME" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' '-' | sed 's/^-*//;s/-*$//')
    FULL_IMAGE_NAME="${DOCKER_USER}/${IMAGE_NAME}:${IMAGE_TAG}"
    
    echo "Logging into Docker Hub..."
    docker login
fi

echo "Building image using $DOCKERFILE_PATH..."
docker build -f "$DOCKERFILE_PATH" -t "$FULL_IMAGE_NAME" .

echo "Pushing image to registry..."
docker push "$FULL_IMAGE_NAME"

echo "-------------------------------------------------------"
echo "SUCCESS!"
echo "Full Image URI: $FULL_IMAGE_NAME"
echo "Use this URI when running ./scripts/deploy-image.sh"
echo "-------------------------------------------------------"
