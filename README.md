![Kubetag](https://github.com/user-attachments/assets/e4c68c7c-affa-4bee-9f10-77430b8c8fb4)
# KubeTag

Track Docker images across your Kubernetes cluster with a simple web interface.

## Features

- Collects container images from Deployments, DaemonSets, and CronJobs
- Clean, dark-mode UI built with ShadCN styling
- Filter by namespace
- Real-time statistics
- Prometheus metrics endpoint for monitoring
- Image version history tracking
- No React - pure vanilla JavaScript

## Quick Start

### Prerequisites

- Go 1.21+
- Access to a Kubernetes cluster
- `kubectl` configured

### Run Locally

```bash
# Clone the repository
git clone https://github.com/huseyinbabal/kubetag.git
cd kubetag

# Install dependencies
go mod download

# Run the server
go run cmd/server/main.go
```

Visit `http://localhost:8080` in your browser.

### Docker

```bash
docker build -t kubetag .
docker run -p 8080:8080 -v ~/.kube/config:/root/.kube/config kubetag
```

## Quick Start with Docker Compose

### Prerequisites
- Docker and Docker Compose
- kubectl configured with cluster access
- **For EKS clusters**: AWS CLI configured with appropriate credentials

### Running the Application

1. Clone the repository:
```bash
git clone https://github.com/huseyinbabal/kubetag.git
cd kubetag
```

2. **For EKS Clusters**: Ensure AWS credentials are configured
```bash
aws configure
# or
export AWS_PROFILE=your-profile
```

3. Start all services:
```bash
docker-compose up -d
```

4. Access the application:
- UI: http://localhost:8080
- PostgreSQL: localhost:5432

5. View logs:
```bash
docker-compose logs -f kubetag
```

6. Stop services:
```bash
docker-compose down
```

### Configuration

#### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| DB_HOST | postgres | Database host |
| DB_PORT | 5432 | Database port |
| DB_USER | postgres | Database user |
| DB_PASSWORD | postgres | Database password |
| DB_NAME | kubetag | Database name |
| DB_SSLMODE | disable | SSL mode |
| AWS_REGION | eu-central-1 | AWS region (for EKS) |
| AWS_PROFILE | default | AWS profile (for EKS) |

#### Kubernetes Authentication

**Standard Kubernetes:**
- Ensure `~/.kube/config` is properly configured
- No additional setup needed

**AWS EKS:**
- Install and configure AWS CLI
- Ensure `~/.aws/credentials` contains valid credentials
- Both `~/.kube/config` and `~/.aws` are mounted in the container

### Standalone Docker Run (without Docker Compose)

For EKS clusters:
```bash
docker build -t kubetag .

docker run -d \
  --name kubetag-postgres \
  -e POSTGRES_PASSWORD=postgres \
  -e POSTGRES_DB=kubetag \
  -p 5432:5432 \
  postgres:15-alpine

# Wait for PostgreSQL to be ready
sleep 5

docker run -p 8080:8080 \
  -e DB_HOST=host.docker.internal \
  -e AWS_REGION=eu-central-1 \
  -v ~/.kube/config:/root/.kube/config:ro \
  -v ~/.aws:/root/.aws:ro \
  kubetag
```

For standard Kubernetes:
```bash
docker run -p 8080:8080 \
  -e DB_HOST=host.docker.internal \
  -v ~/.kube/config:/root/.kube/config:ro \
  kubetag
```

### Development Mode

For local development without Docker:

1. Start PostgreSQL:
```bash
docker run -d \
  --name kubetag-postgres \
  -e POSTGRES_PASSWORD=postgres \
  -e POSTGRES_DB=kubetag \
  -p 5432:5432 \
  postgres:15-alpine
```

2. Set environment variables:
```bash
export DB_HOST=localhost
export DB_PORT=5432
export DB_USER=postgres
export DB_PASSWORD=postgres
export DB_NAME=kubetag
export DB_SSLMODE=disable
```

3. Run the application:
```bash
go run cmd/kubetag/main.go
```

## Troubleshooting

### EKS Authentication Issues

If you see errors like `exec: executable aws not found`:
- Ensure AWS CLI is installed in the container (handled by Dockerfile)
- Verify AWS credentials are mounted correctly
- Check that your kubeconfig uses the correct AWS profile

### Database Connection Issues

If the application can't connect to the database:
- Ensure PostgreSQL is running and healthy
- Check `DB_HOST` environment variable
- For standalone Docker, use `host.docker.internal` instead of `localhost`
- For Docker Compose, use service name `postgres`

### Permission Issues

If you get permission errors:
- Ensure kubeconfig has proper cluster permissions
- For EKS, verify IAM role/user has necessary permissions
- Check RBAC settings in your cluster

## Architecture
```
┌─────────────────┐
│   Web UI        │
│  (Port 8080)    │
└────────┬────────┘
         │
┌────────▼────────┐      ┌──────────────┐
│   KubeTag App   │─────▶│  PostgreSQL  │
│  (Go Binary)    │      │  (Port 5432) │
└────────┬────────┘      └──────────────┘
         │
┌────────▼────────┐
│  Kubernetes API │
│   (via kubectl) │
└─────────────────┘
```

### Deploy to Kubernetes

```bash
helm repo add kubetag https://huseyinbabal.github.io/huseyinbabal/charts
helm install kubetag huseyinbabal/kubetag --namespace kubetag --create-namespace
```

## API

### GET `/api/images`

Fetch all container images from the cluster.

**Query Parameters:**

- `namespace` (optional) - Filter by namespace

**Response:**

```json
{
  "images": [
    {
      "name": "nginx",
      "tag": "1.21",
      "resourceType": "Deployment",
      "resourceName": "my-app",
      "namespace": "default",
      "containers": ["web"]
    }
  ],
  "total": 1
}
```

### GET `/api/images/:name/history`

Get the version history for a specific image.

**Response:**

```json
{
  "image_name": "nginx",
  "tags": [
    {
      "tag": "1.21",
      "first_seen": "2024-01-01T00:00:00Z",
      "last_seen": "2024-01-02T00:00:00Z",
      "resource_type": "Deployment",
      "resource_name": "my-app",
      "namespace": "default",
      "container": "web",
      "active": true
    }
  ]
}
```

## Prometheus Metrics

KubeTag exposes Prometheus metrics at `/metrics` endpoint.

### Available Metrics

- `kubetag_image_info` - Information about container images running in the cluster
  - Labels: `image_name`, `tag`, `repository`, `resource_type`, `resource_name`, `namespace`, `container`
- `kubetag_image_tag_info` - Detailed information about image tags
  - Labels: `image_name`, `tag`, `resource_type`, `resource_name`, `namespace`
- `kubetag_image_version_count` - Count of different versions per image
  - Labels: `image_name`, `namespace`

### Prometheus Configuration

Add the following to your `prometheus.yml`:

```yaml
scrape_configs:
  - job_name: "kubetag"
    static_configs:
      - targets: ["kubetag:8080"]
    metrics_path: "/metrics"
```

For Kubernetes ServiceMonitor (if using Prometheus Operator):

```yaml
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: kubetag
  namespace: default
spec:
  selector:
    matchLabels:
      app: kubetag
  endpoints:
    - port: http
      path: /metrics
      interval: 30s
```

## Configuration

Environment variables:

- `PORT` - Server port (default: 8080)
- `WATCH_NAMESPACES` - Namespaces to watch, comma-separated or "_" for all (default: "_")

## Troubleshooting

### EKS Authentication Issues

**Problem:** `Unable to locate credentials` or `exec: executable aws failed`

**Solutions:**

1. **Use AWS Access Keys (Recommended for Docker)**:
```bash
# Export credentials before starting
export AWS_ACCESS_KEY_ID=your_access_key
export AWS_SECRET_ACCESS_KEY=your_secret_key
export AWS_SESSION_TOKEN=your_token  # if using temporary credentials

docker-compose up -d
```

2. **Refresh AWS SSO Session**:
```bash
aws sso login --profile your-profile
docker-compose restart kubetag
```

3. **Use IAM Role (EC2/ECS)**:
If running on AWS infrastructure, attach an IAM role with EKS access.

4. **Alternative: Test with Minikube**:
```bash
minikube start
kubectl config use-context minikube
docker-compose up -d
```

### Verify AWS Credentials in Container
```bash
docker exec -it kubetag-app aws sts get-caller-identity
```

## License

MIT
