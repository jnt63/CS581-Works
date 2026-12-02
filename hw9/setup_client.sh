export PROJECT_ID="firstproject-508221"
export ZONE="us-central1-a"
export CLIENT_VM="http-client-vm"
export BUCKET_NAME="jasont63-nta"
export DEPLOYMENT="server-gke-k8s"
export K8S_NAMESPACE="server-nspce"

export EXTERNAL_IP=$(kubectl get service "$DEPLOYMENT" \
	--namespace="$K8S_NAMESPACE" \
	-o jsonpath='{.status.loadBalancer.ingress[0].ip}')
	
gcloud compute instances create "$CLIENT_VM" \
    --project="$PROJECT_ID" \
    --zone="$ZONE" \
    --machine-type="e2-micro" \
	--image-family=ubuntu-2404-lts-amd64 \
    --image-project=ubuntu-os-cloud \
	--scopes=storage-ro \
	--metadata="ex_ip=${EXTERNAL_IP}" \
	--metadata-from-file=startup-script=./client/startup-script.sh