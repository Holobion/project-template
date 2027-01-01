# Deployment

My Project ships as a single container image. This guide covers two ways to run it:

- [Docker Compose](#option-a-docker-compose): one machine, the simplest setup.
- [Kubernetes with Helm](#option-b-kubernetes-with-helm): the chart in [`helm/`](../helm).

## What the application needs

| Item | Details |
| ---- | ------- |
| Container image | `ghcr.io/holobion/my-project`. Tags: the version (for example `0.1.0`), `latest` and `sha-<short>`. |
| Port | The container serves plain HTTP on port `8080`. Put a reverse proxy or an Ingress with HTTPS in front of it. |

The image exists only once the first release is published. Pin a version instead of `latest` for anything you care about, so that a restart never changes the running version.

The first time an image is published, GitHub may create the package as private. To let everyone pull it, open the package page, then **Package settings**, **Change visibility**.

## Option A: Docker Compose

Requirements: Docker with the Compose plugin.

Build and start the application in the background:

```bash
docker compose up -d --build
```

Open `http://localhost:8080`, or the port set in the `APP_PORT` environment variable. To follow the logs:

```bash
docker compose logs -f app
```

To run the published image instead of building it, replace `build: .` in `docker-compose.yml` with:

```yaml
image: ghcr.io/holobion/my-project:0.1.0
```

## Option B: Kubernetes with Helm

Requirements: a Kubernetes cluster, [Helm](https://helm.sh/docs/intro/install/) and an ingress controller. The full list of values is in [`helm/README.md`](../helm/README.md).

### 1. Download the sub-charts

```bash
helm repo add bitnami https://charts.bitnami.com/bitnami
```

```bash
helm dependency build ./helm
```

### 2. Write your values file

Create `values-prod.yaml` with only what differs from `helm/values.yaml`:

```yaml
image:
  tag: "0.1.0"

ingress:
  className: "traefik"
  hosts:
    - host: my-project.example.com
      paths:
        - path: /
          pathType: Prefix
```

### 3. Install

```bash
helm upgrade --install my-project ./helm -n my-project --create-namespace -f values-prod.yaml
```

```bash
kubectl get pods,ingress -n my-project
```

To upgrade, change the image tag and run the same `helm upgrade --install` command again.

### With PostgreSQL

The chart gives the application `POSTGRES_HOST`, `POSTGRES_PORT`, `POSTGRES_USER`, `POSTGRES_PASSWORD` and `POSTGRES_DB`, from a bundled database or from your own server.

**Bundled database.** Create the Secret first, so that no password ends up in a values file or in Git. `postgres-password` is the one of the administrator, `password` is the one of the application:

```bash
kubectl create secret generic my-project-postgresql -n my-project --from-literal=postgres-password='<admin password>' --from-literal=password='<password>'
```

```yaml
postgresql:
  enabled: true
  auth:
    existingSecret: my-project-postgresql
```

Without `existingSecret`, the sub-chart generates random passwords. Do not rely on this with Argo CD, which would generate new ones at each synchronisation.

**Existing server.** Create a Secret with the password of the database user:

```bash
kubectl create secret generic my-project-database -n my-project --from-literal=password='<password>'
```

```yaml
externalDatabase:
  host: db.example.com
  port: 5432
  user: app
  database: app
  existingSecret: my-project-database
```

### With Argo CD

Argo CD can deploy the chart directly, with `path: helm` as the source and your own values file as a second source. Keep the Application name stable, because resource names derive from it.

### Uninstall

```bash
helm uninstall my-project -n my-project
```

The volume of the bundled PostgreSQL survives. Delete it with `kubectl delete pvc` only when you want to lose the data.

## Troubleshooting

| Symptom | Likely cause |
| ------- | ------------ |
| Pod in `ImagePullBackOff` | The version is not released yet, or the package is private. See [What the application needs](#what-the-application-needs). |
| Pod in `CreateContainerConfigError` | The Secret of the database does not exist in the namespace, or lacks the `password` key. |
| Pod restarts without an application error | The application does not answer on `GET /` on port `8080`. Change `livenessProbe` and `readinessProbe` if it uses another path. |
| `helm dependency build` fails | The PostgreSQL sub-chart cannot be downloaded. Check your access to `charts.bitnami.com` and `registry-1.docker.io`. |
| `pending` Ingress address | No ingress controller matches `ingress.className`. |
