#!/usr/bin/env bash
set -euo pipefail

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

echo "enabling services"
gcloud services enable \
    container.googleapis.com \
    artifactregistry.googleapis.com \
    cloudbuild.googleapis.com \
    storage.googleapis.com \
    pubsub.googleapis.com \
    logging.googleapis.com \
    iam.googleapis.com 
	
if ! gcloud pubsub topics describe "$TOPIC_NAME" >/dev/null 2>&1; then
    gcloud pubsub topics create "$TOPIC_NAME"
fi

if ! gcloud pubsub subscriptions describe "$SUB_NAME" >/dev/null 2>&1; then
    gcloud pubsub subscriptions create "$SUB_NAME" --topic="$TOPIC_NAME"
fi

echo "creating docker repo"
gcloud artifacts repositories describe "${REPO_NAME}" \
    --location="$REGION" >/dev/null 2>&1 || \
gcloud artifacts repositories create "$REPO_NAME" \
	--repository-format=docker	\
	--location=us-central1	\
	--description="Docker repository"
	
gcloud builds submit \
	--tag "$IMAGE_URI" \
	server 
	
echo "setting up permissions for GKE service account"	
gcloud iam service-accounts describe "$SA_WEB_EMAIL" --project="$PROJECT_ID" >/dev/null 2>&1 || \
	gcloud iam service-accounts create "$SA_WEB_NAME" \
		--display-name="WEB-GKE-SA"  
sleep 5	
for ROLE in \
    roles/storage.objectViewer \
    roles/pubsub.publisher \
    roles/logging.logWriter
do
    gcloud projects add-iam-policy-binding "$PROJECT_ID" \
        --member="serviceAccount:${SA_WEB_EMAIL}" \
        --role="$ROLE" \
        --quiet
done

echo "creating clusters"
gcloud container clusters create-auto "$CLUSTER_NAME" --location="$REGION" 
gcloud container clusters get-credentials "$CLUSTER_NAME" --location="$REGION" 

echo "setting permissions to use gcloud bucket"
kubectl create namespace "$K8S_NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -
kubectl create serviceaccount "$K8S_SA" \
	--namespace="$K8S_NAMESPACE" \
	--dry-run=client -o yaml | kubectl apply -f -
	
gcloud iam service-accounts add-iam-policy-binding "$SA_WEB_EMAIL" \
    --role="roles/iam.workloadIdentityUser" \
    --member="serviceAccount:${PROJECT_ID}.svc.id.goog[${K8S_NAMESPACE}/${K8S_SA}]" \
    --project="$PROJECT_ID"
	
kubectl annotate serviceaccount "$K8S_SA" \
	--namespace="$K8S_NAMESPACE" \
	"iam.gke.io/gcp-service-account=${SA_WEB_EMAIL}" \
	--overwrite
	
echo "deploying k8s"
	
kubectl create deployment "$DEPLOYMENT" \
	--image="$IMAGE_URI" \
	--port=8080 \
	--namespace="$K8S_NAMESPACE" \
	--dry-run=client -o yaml | kubectl apply -f -
	
kubectl set serviceaccount deployment/${DEPLOYMENT} "$K8S_SA" \
    --namespace="$K8S_NAMESPACE"	
	
kubectl expose deployment "$DEPLOYMENT" \
	--type LoadBalancer --port 80 --target-port 8080 \
	--namespace="$K8S_NAMESPACE" \
	--dry-run=client -o yaml | kubectl apply -f -
	
kubectl set serviceaccount "deployment/${DEPLOYMENT}" "$K8S_SA" \
    --namespace="$K8S_NAMESPACE"
	
kubectl rollout status "deployment/${DEPLOYMENT}" --namespace="$K8S_NAMESPACE"

#subscriber SA
echo "setting up subscriber"

if ! gcloud iam service-accounts describe "$SA_SUB_EMAIL" >/dev/null 2>&1; then
	gcloud iam service-accounts create "$SA_SUB_NAME" \
		--description="SA to be used in VM to run subscriber" \
		--display-name="subscriber-sa"
fi

gcloud projects add-iam-policy-binding "${PROJECT_ID}" \
	--member="serviceAccount:${SA_SUB_EMAIL}" \
	--role="roles/pubsub.subscriber"
	
echo "Subscriber"
gcloud compute instances create "$VM_SUB_NAME" \
	--zone="$ZONE" \
	--machine-type="e2-micro" \
	--service-account="$SA_SUB_EMAIL" \
	--scopes="cloud-platform" \
	--metadata-from-file=\
startup-script=./subscriber/startup_subscriber.sh,\
app_code=./subscriber/reporter.py,\
app_reqs=./subscriber/requirements.txt

EXTERNAL_IP=""
while [[ -z "$EXTERNAL_IP" ]]; do
    echo "Waiting for LoadBalancer External IP"
    sleep 5
	EXTERNAL_IP=$(kubectl get service "$DEPLOYMENT" \
        --namespace="$K8S_NAMESPACE" \
        -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
done

echo "Service URL : http://${EXTERNAL_IP}/"
