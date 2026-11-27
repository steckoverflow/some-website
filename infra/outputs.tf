output "frontend_url" {
  description = "Public frontend URL. The application itself requires Basic Auth."
  value       = google_cloud_run_v2_service.frontend.uri
}

output "backend_url" {
  description = "Private Cloud Run backend URL."
  value       = google_cloud_run_v2_service.backend.uri
}

output "artifact_image_prefix" {
  description = "Artifact Registry prefix used by the deploy workflow."
  value       = local.image_prefix
}
