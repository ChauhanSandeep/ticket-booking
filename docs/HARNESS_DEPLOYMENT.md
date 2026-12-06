# Harness deployment

This repository contains the application container, Kubernetes resources, and
a Harness pipeline template:

- `.harness/pipeline.yaml`
- `deploy/k8s/namespace.yaml`
- `deploy/k8s/configmap.yaml`
- `deploy/k8s/secret.example.yaml`
- `deploy/k8s/deployment.yaml`
- `deploy/k8s/service.yaml`

## Harness setup

Create these Harness resources before importing the pipeline:

1. A GitHub connector with read access to this repository.
2. A Docker registry connector and an image repository.
3. A Kubernetes connector for the target cluster and namespace.
4. A CI build-cluster connector for the `harness-ci` namespace, or change the
   pipeline to use another CI infrastructure.
5. A Harness Service named `ticket_booking` with a Kubernetes Service
   Definition. Add the Kubernetes manifests from `deploy/k8s/` and configure
   the Docker artifact repository. The deployment manifest uses the artifact
   image and the pipeline supplies the sequence ID as its tag.
6. A Harness Environment and Kubernetes infrastructure definition pointing to
   the target namespace.

Replace every `REPLACE_*` value in `.harness/pipeline.yaml` with the
corresponding Harness identifier.

## Cluster setup

Install a Harness Delegate in the cluster and ensure it is connected. The
Delegate needs outbound HTTPS access to Harness and the source/image
registries. The Kubernetes service account used by the connector must be able
to list, get, create, watch, and delete the resources in the deployment
namespace.

Apply the namespace, ConfigMap, Secret, Deployment, and Service from
`deploy/k8s/`. Do not commit `secret.example.yaml` after replacing its values;
create the real Secret through the cluster secret manager or Harness.

Before applying the ConfigMap, replace the example database hostname with the
reachable PostgreSQL endpoint. The database must already exist and accept
connections from the application namespace. Flyway applies the schema
migration on the first production startup.

## Required values

- Harness account, organization, and project identifiers
- GitHub, registry, build-cluster, and Kubernetes connector identifiers
- Container registry repository path
- Harness environment and infrastructure identifiers
- PostgreSQL JDBC URL, username, and password
- Kubernetes namespace
- Public DNS name and TLS configuration, if the example Ingress is used
- Replica, CPU, and memory limits appropriate for the target cluster
