# Lab 6: Infrastructure as Code - Render PostgreSQL + Docker web service from GHCR

# 1. Provider plugin
terraform {
  required_providers {
    render = {
      source  = "render-oss/render"
      version = "~> 1.7"
    }
  }
}

# 2. Connection to the Render account (values come from terraform.tfvars)
provider "render" {
  api_key  = var.render_api_key
  owner_id = var.render_owner_id
}

# 3. Input variables
variable "render_api_key" {
  description = "Render API key (Account Settings -> API Keys)"
  type        = string
  sensitive   = true
}

variable "render_owner_id" {
  description = "Render workspace id, e.g. tea-xxxxxxxxxxxxxxxxxxxx"
  type        = string
}

variable "region" {
  description = "Render region for the database and the web service"
  type        = string
  default     = "frankfurt"
}

variable "image_url" {
  description = "Public Docker image pushed by GitHub Actions"
  type        = string
  default     = "ghcr.io/xom9kkk/caca_azure"
}

# 4. Managed PostgreSQL database
resource "render_postgres" "db" {
  name          = "eventbooking-pgdb2"
  plan          = "free"
  version       = "18"
  region        = var.region
  database_name = "eventsdb"
  database_user = "eventsadmin"
}

# 5. Web service running the pre-built image from GHCR
resource "render_web_service" "app" {
  name   = "eventbooking-app"
  plan   = "free"
  region = var.region

  runtime_source = {
    image = {
      image_url = var.image_url
      tag       = "latest"
    }
  }

  env_vars = {
    # Render gives postgresql://...; SQLAlchemy needs the psycopg2 driver prefix
    DATABASE_URL = {
      value = replace(
        render_postgres.db.connection_info.internal_connection_string,
        "/^postgres(ql)?:/",
        "postgresql+psycopg2:"
      )
    }
    PORT        = { value = "5000" }
    APP_VERSION = { value = "render-1" }
  }
}

# 6. Outputs
output "app_url" {
  description = "Public URL of the web service"
  value       = render_web_service.app.url
}
