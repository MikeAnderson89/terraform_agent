output "service_url" {
  description = "HTTPS endpoint of the Flask service; invocation requires Cloud Run invoker permission."
  value       = google_cloud_run_v2_service.web.uri
}
