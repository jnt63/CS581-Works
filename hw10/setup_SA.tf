
#set up service accounts and permissions
resource "google_service_account" "sa_web" {
  account_id   = "sa-web"
  display_name = "web-server-sa"
  description  = "SA to be used in VM to run web server"
}

resource "google_service_account" "sa_sub" {
  account_id   = "sa-sub"
  display_name = "subscriber-sa"
  description  = "SA to be used in VM to run subscriber"
}

# Web SA project-level roles
resource "google_project_iam_member" "web_roles" {
  for_each = toset([
    "roles/pubsub.publisher",
    "roles/monitoring.metricWriter",
    "roles/logging.logWriter"
  ])
  project = var.project_id
  role    = each.key
  member  = "serviceAccount:${google_service_account.sa_web.email}"
}

# Subscriber SA project-level role
resource "google_project_iam_member" "sub_role" {
  project = var.project_id
  role    = "roles/pubsub.subscriber"
  member  = "serviceAccount:${google_service_account.sa_sub.email}"
}