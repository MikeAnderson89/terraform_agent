resource "google_storage_bucket" "uploads" {
  name                        = "fixture-${var.environment}-uploads"
  location                    = "US"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
}
