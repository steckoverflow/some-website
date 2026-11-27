locals {
  services = toset([
    "artifactregistry.googleapis.com",
    "firestore.googleapis.com",
    "iamcredentials.googleapis.com",
    "run.googleapis.com",
    "secretmanager.googleapis.com",
  ])

  image_prefix = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.images.repository_id}"
}

resource "google_project_service" "required" {
  for_each = local.services

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}

resource "google_artifact_registry_repository" "images" {
  project       = var.project_id
  location      = var.region
  repository_id = "${var.application_name}-images"
  format        = "DOCKER"

  depends_on = [google_project_service.required]
}

resource "google_firestore_database" "messages" {
  project                 = var.project_id
  name                    = var.firestore_database_name
  location_id             = var.region
  type                    = "FIRESTORE_NATIVE"
  delete_protection_state = "DELETE_PROTECTION_ENABLED"
  deletion_policy         = "ABANDON"

  depends_on = [google_project_service.required]
}

resource "google_firestore_field" "message_expiry" {
  project    = var.project_id
  database   = google_firestore_database.messages.name
  collection = "messages"
  field      = "expires_at"
  ttl_config {}
}

resource "google_secret_manager_secret" "basic_auth" {
  project   = var.project_id
  secret_id = var.basic_auth_secret_id

  replication {
    user_managed {
      replicas {
        location = var.region
      }
    }
  }

  depends_on = [google_project_service.required]
}

resource "google_service_account" "frontend" {
  project      = var.project_id
  account_id   = "${var.application_name}-frontend"
  display_name = "${var.application_name} frontend"
}

resource "google_service_account" "backend" {
  project      = var.project_id
  account_id   = "${var.application_name}-backend"
  display_name = "${var.application_name} backend"
}

resource "google_project_iam_member" "backend_firestore" {
  project = var.project_id
  role    = "roles/datastore.user"
  member  = "serviceAccount:${google_service_account.backend.email}"
}

resource "google_secret_manager_secret_iam_member" "frontend_basic_auth" {
  project   = var.project_id
  secret_id = google_secret_manager_secret.basic_auth.secret_id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.frontend.email}"
}

resource "google_cloud_run_v2_service" "backend" {
  project  = var.project_id
  name     = "${var.application_name}-backend"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    service_account = google_service_account.backend.email

    scaling {
      min_instance_count = 0
      max_instance_count = 1
    }

    containers {
      image = "${local.image_prefix}/backend:${var.image_tag}"

      ports {
        container_port = 8080
      }

      resources {
        cpu_idle = true
        limits = {
          cpu    = "1"
          memory = "512Mi"
        }
      }

      env {
        name  = "FIRESTORE_PROJECT_ID"
        value = var.project_id
      }

      env {
        name  = "FIRESTORE_DATABASE"
        value = google_firestore_database.messages.name
      }
    }
  }

  depends_on = [
    google_artifact_registry_repository.images,
    google_project_iam_member.backend_firestore,
  ]
}

resource "google_cloud_run_v2_service_iam_member" "frontend_to_backend" {
  project  = var.project_id
  location = google_cloud_run_v2_service.backend.location
  name     = google_cloud_run_v2_service.backend.name
  role     = "roles/run.invoker"
  member   = "serviceAccount:${google_service_account.frontend.email}"
}

resource "google_cloud_run_v2_service" "frontend" {
  project  = var.project_id
  name     = "${var.application_name}-frontend"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_ALL"

  template {
    service_account = google_service_account.frontend.email

    scaling {
      min_instance_count = 0
      max_instance_count = 1
    }

    containers {
      image = "${local.image_prefix}/frontend:${var.image_tag}"

      ports {
        container_port = 8080
      }

      resources {
        cpu_idle = true
        limits = {
          cpu    = "1"
          memory = "256Mi"
        }
      }

      env {
        name  = "BACKEND_URL"
        value = google_cloud_run_v2_service.backend.uri
      }

      env {
        name = "BASIC_AUTH_CREDENTIALS"
        value_source {
          secret_key_ref {
            secret  = google_secret_manager_secret.basic_auth.secret_id
            version = "latest"
          }
        }
      }
    }
  }

  depends_on = [
    google_cloud_run_v2_service_iam_member.frontend_to_backend,
    google_secret_manager_secret_iam_member.frontend_basic_auth,
  ]
}

resource "google_cloud_run_v2_service_iam_member" "frontend_public" {
  project  = var.project_id
  location = google_cloud_run_v2_service.frontend.location
  name     = google_cloud_run_v2_service.frontend.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}
