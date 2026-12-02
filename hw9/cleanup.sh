#!/usr/bin/env bash


export REGION="us-central1"
export ZONE="us-central1-a"
export MACHINE_TYPE="e2-micro"
export NETWORK_TAG="web-server"

export PROJECT_ID="firstproject-508221"
export BUCKET_NAME="jasont63-nta"
export TOPIC_NAME="forbidden-country-events"
export SUB_NAME="forbidden-country-sub"

export REPO_NAME="web-server-repo"
export IMAGE_NAME="py-server-image"
export CLUSTER_NAME="server-cluster"

export VM_SUB_NAME="sub-microservice"
export K8S_SA="server-sa"
export K8S_NAMESPACE="server-nspce"
export IMAGE_URI="${REGION}-docker.pkg.dev/${PROJECT_ID}/${REPO_NAME}/${IMAGE_NAME}:tag1"
export DEPLOYMENT="server-gke-k8s"

export SA_WEB_NAME="sa-web"
export SA_WEB_EMAIL="${SA_WEB_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"

export SA_SUB_NAME="sa-sub"
export SA_SUB_EMAIL="${SA_SUB_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"

gcloud container clusters get-credentials "$CLUSTER_NAME" --location="$REGION"

kubectl delete service "$DEPLOYMENT" --namespace="$K8S_NAMESPACE" --ignore-not-found=true
kubectl delete namespace "$K8S_NAMESPACE" --ignore-not-found=true
gcloud container clusters delete "$CLUSTER_NAME" --location="$REGION" --quiet

gcloud artifacts repositories delete "$REPO_NAME" --location="$REGION" --quiet	
		
gcloud pubsub subscriptions delete "$SUB_NAME" --project="$PROJECT_ID" --quiet		
gcloud pubsub topics delete "$TOPIC_NAME" --project="$PROJECT_ID" --quiet

gcloud iam service-accounts delete "$SA_WEB_EMAIL" --project="$PROJECT_ID" --quiet
gcloud iam service-accounts delete "$SA_SUB_EMAIL" --project="$PROJECT_ID" --quiet
		
gcloud compute instances delete "$VM_SUB_NAME" --zone="$ZONE" --quiet

echo "Cleanup done"
