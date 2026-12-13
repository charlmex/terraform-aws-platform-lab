variable "hapi_image" {
  description = "HAPI FHIR JPA server image. Pin a version: 'latest' makes plans lie about what will run."
  type        = string
  default     = "hapiproject/hapi:v8.8.0-1"
}
