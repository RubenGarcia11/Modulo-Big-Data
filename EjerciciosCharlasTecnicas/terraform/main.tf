terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0.1"
    }
  }
}

provider "docker" {}

resource "docker_image" "jupyter" {
  name = "jupyter/datascience-notebook:latest"
}

resource "docker_container" "jupyter" {
  image = docker_image.jupyter.image_id
  name  = "laboratorio_ia"

  ports {
    internal = 8888
    external = 8888
  }
}
