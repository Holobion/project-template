# My Project Helm chart

Helm chart that deploys My Project on Kubernetes. The step-by-step guide is in [`docs/deployment.md`](../docs/deployment.md).

## What it creates

| Resource | Condition |
| -------- | --------- |
| Deployment, Service | Always |
| Ingress | `ingress.enabled` (default `true`) |
| ServiceAccount | `serviceAccount.create` |
| NetworkPolicy | `networkPolicy.enabled` |
| PostgreSQL (StatefulSet, Services, PVC) | `postgresql.enabled`, from the Bitnami sub-chart |

## Main values

| Value | Default | Purpose |
| ----- | ------- | ------- |
| `image.repository` | `ghcr.io/holobion/my-project` | Container image. |
| `image.tag` | `""` | Image tag. Falls back to `appVersion`, the last released version. |
| `imagePullSecrets` | `[]` | Pull secrets, for a private image. |
| `replicaCount` | `1` | Number of application pods. |
| `service.targetPort` | `8080` | Port the container listens on. |
| `env` | `PORT: "8080"` | Environment variables of the application. Never put a secret here. |
| `ingress.className` | `traefik` | Ingress class. |
| `ingress.hosts` | `my-project.example.com` | Hostnames served by the Ingress. |
| `postgresql.enabled` | `false` | Deploy a PostgreSQL next to the application. |
| `postgresql.auth.existingSecret` | `""` | Secret with the keys `postgres-password` and `password`. |
| `externalDatabase.host`, `.port`, `.user`, `.database` | empty host, `5432`, `app`, `app` | Your own PostgreSQL server, used when `postgresql.enabled` is `false`. |
| `externalDatabase.existingSecret` | `""` | Secret holding its password, under the key `externalDatabase.existingSecretPasswordKey` (`password`). |
| `networkPolicy.enabled` | `false` | Restrict traffic to ingress on the application port and egress to DNS and PostgreSQL. |
| `serviceAccount.create` | `false` | Create a dedicated ServiceAccount without a mounted API token. |
| `securityContext`, `podSecurityContext` | `{}` | Container and pod security settings. |

Every value is documented in [`values.yaml`](values.yaml).

## Useful commands

Run them from the repository root, after `helm repo add bitnami https://charts.bitnami.com/bitnami`.

```bash
helm dependency build ./helm
```

```bash
helm lint ./helm --strict
```

```bash
helm template my-project ./helm -f values-prod.yaml
```

To move to a newer PostgreSQL sub-chart, update the version pinned in `Chart.lock`:

```bash
helm dependency update ./helm
```

## Versions

`appVersion` follows the releases automatically. Raise the chart `version` by hand when you change the templates or the default values.

## Naming

Resource names derive from the release name. Keep it stable once the application is deployed, because another name creates new resources.
