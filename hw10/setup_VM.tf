#setting up the vms and firewalls

resource "google_compute_firewall" "allow_web_and_hc" {
  name    = "allow-web-and-hc"
  network = "default"

  allow {
    protocol = "tcp"
    ports    = ["8080"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["web-server"]
  depends_on    = [google_project_service.apis]
}

#creating the 2 vms in different zones
resource "google_compute_instance" "web_vms" {
  count        = 2
  name         = "web-vm-${count.index + 1}"
  zone         = var.zones[count.index]
  machine_type = "e2-micro"
  tags         = ["web-server"]
  depends_on   = [null_resource.init_db_schema]

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }

  network_interface {
    network = "default"
    access_config {}
  }

  service_account {
    email  = google_service_account.sa_web.email
    scopes = ["cloud-platform"]
  }

  #metadata and start up scripts
  metadata = {
    zone = var.zones[count.index]
    db_ip = google_sql_database_instance.mysql.public_ip_address
    db_password_b64 = base64encode(var.db_password)
	startup-script  = replace(file("${path.module}/server/startup_server.sh"), "\r\n", "\n")
    app_code        = replace(file("${path.module}/server/server.py"), "\r\n", "\n")
    app_reqs        = replace(file("${path.module}/server/requirements.txt"), "\r\n", "\n")
  }
}

#subscriber VM
resource "google_compute_instance" "sub_vm" {
  name         = "sub-microservice"
  zone         = var.zones[0]
  machine_type = "e2-micro"
  depends_on   = [google_pubsub_subscription.events_sub]

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }

  network_interface {
    network = "default"
    access_config {}
  }

  service_account {
    email  = google_service_account.sa_sub.email
    scopes = ["cloud-platform"]
  }

  metadata = {
	startup-script = replace(file("${path.module}/subscriber/startup_subscriber.sh"), "\r\n", "\n")
    app_code       = replace(file("${path.module}/subscriber/reporter.py"), "\r\n", "\n")
    app_reqs       = replace(file("${path.module}/subscriber/requirements.txt"), "\r\n", "\n")
  }
}

#setting up load balancer
resource "google_compute_address" "web_lb_ip" {
  name   = "web-lb-ip"
  region = var.region
}

resource "google_compute_http_health_check" "web_http_hc" {
  name                = "web-http-hc"
  port                = 8080
  check_interval_sec  = 5
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 2
}

resource "google_compute_target_pool" "web_target_pool" {
  name          = "web-target-pool"
  region        = var.region
  instances     = google_compute_instance.web_vms[*].self_link
  health_checks = [google_compute_http_health_check.web_http_hc.name]
}

resource "google_compute_forwarding_rule" "web_forwarding_rule" {
  name       = "web-forwarding-rule"
  region     = var.region
  port_range = "8080"
  ip_address = google_compute_address.web_lb_ip.address
  target     = google_compute_target_pool.web_target_pool.self_link
}

output "load_balancer_url" {
  value = "http://${google_compute_forwarding_rule.web_forwarding_rule.ip_address}:8080/0.html"
}

output "mysql_public_ip" {
  value = google_sql_database_instance.mysql.public_ip_address
}