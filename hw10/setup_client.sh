export PROJECT_ID="firstproject-508221"
export ZONE="us-central1-a"
export CLIENT_VM="http-client-vm"
export BUCKET_NAME="jasont63-nta"

export EXTERNAL_IP=$(gcloud compute forwarding-rules describe web-forwarding-rule \
	--region=us-central1 \
	--format="value(IPAddress)")
	
gcloud compute instances create "$CLIENT_VM" \
    --project="$PROJECT_ID" \
    --zone="$ZONE" \
    --machine-type="e2-micro" \
	--image-family=ubuntu-2404-lts-amd64 \
    --image-project=ubuntu-os-cloud \
	--scopes=storage-ro \
	--metadata="ex_ip=${EXTERNAL_IP}" \
	--metadata-from-file=startup-script=./client/startup_client.sh