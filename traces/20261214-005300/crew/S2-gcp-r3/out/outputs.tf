output "service_uri" {
  description = "Quote API URI; internal ingress and Cloud Run authentication apply."
  value       = google_cloud_run_v2_service.quote.uri
}
