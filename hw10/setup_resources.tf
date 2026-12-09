#setting up resources for services

resource "google_storage_bucket_iam_member" "web_bucket_viewer" {
  bucket = var.bucket_name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.sa_web.email}"
}

#creating pub sub service
resource "google_pubsub_topic" "events" {
  name       = "forbidden-country-events"
  depends_on = [google_project_service.apis]
}

resource "google_pubsub_subscription" "events_sub" {
  name  = "forbidden-country-sub"
  topic = google_pubsub_topic.events.id
}


#setting up sql database
resource "google_sql_database_instance" "mysql" {
  name             = "mysql-metadata-instance"
  region           = var.region
  database_version = "MYSQL_8_4"
  depends_on       = [google_project_service.apis]

  settings {
    edition           = "ENTERPRISE"
    tier              = "db-custom-2-8192"
    disk_size         = 100
    disk_type         = "PD_SSD"
    availability_type = "ZONAL"
    activation_policy = "ALWAYS"
	
	user_labels = {
      deployment-name = "my-deployment"
    }
	
    backup_configuration {
      enabled = false
    }

    ip_configuration {
      ipv4_enabled = true
      authorized_networks {
        name  = "allow-all"
        value = "0.0.0.0/0"
      }
    }
  }

  deletion_protection = false
}

resource "google_sql_database" "web_metadata_db" {
  name     = "web_metadata_db"
  instance = google_sql_database_instance.mysql.name
}

resource "google_sql_user" "root" {
  name     = "root"
  instance = google_sql_database_instance.mysql.name
  host     = "%"
  password = var.db_password
}

# Run setup_schema.py once after DB and user are ready
resource "null_resource" "init_db_schema" {
  depends_on = [
    google_sql_database.web_metadata_db,
    google_sql_user.root
  ]

  provisioner "local-exec" {
    command = "python setup_schema.py"

    environment = {
      DB_HOST     = google_sql_database_instance.mysql.public_ip_address
      DB_USER     = "root"
      DB_PASSWORD = var.db_password
      DB_NAME     = "web_metadata_db"
    }
  }
}