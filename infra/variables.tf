variable "project_id" {
  description = "Existing GCP project ID that hosts the demo."
  type        = string
}

variable "region" {
  description = "GCP region for Cloud Run, Artifact Registry, Firestore, and the auth secret."
  type        = string
  default     = "europe-north1"
}

variable "image_tag" {
  description = "Immutable image tag, normally the Git commit SHA."
  type        = string
}

variable "application_name" {
  description = "Base name used for GCP resources."
  type        = string
  default     = "some-website"
}

variable "firestore_database_name" {
  description = "Named Firestore Native database. Do not use (default) for this demo."
  type        = string
  default     = "messages"

  validation {
    condition     = var.firestore_database_name != "(default)"
    error_message = "firestore_database_name must be a new named database, not (default)."
  }
}

variable "basic_auth_secret_id" {
  description = "Secret Manager secret holding frontend Basic Auth credentials as username:password."
  type        = string
  default     = "some-website-basic-auth"
}
