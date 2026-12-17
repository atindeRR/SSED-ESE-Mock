# TaskFlow mock deployment

Abhishek Tripathi · 202401100300010 · CSE AI · Section A

The [personal fork](https://github.com/AbhishekTripathi2005/SSED-ESE-Mock) follows the six-lab README. No additional paper or CI workflow was supplied. Codex assisted with implementation, execution, debugging and documentation. See [answers](ANSWERS.md) and [evidence](evidence/).

## Host and VM

Run in WSL Ubuntu from the repository root with Docker Desktop integration. Use a fresh checkout named SSED-ESE-Mock. The project name determines the shared network. Generate .env only once. Existing applications occupied ports 5000 and 3000, so the registry listens on 5001, the API uses internal TCP 3100 and Grafana uses 3300. Use loopback HTTP only for this local exercise.

```bash
bash setup-env.sh
docker run -d --name taskflow-registry -p 127.0.0.1:5001:5000 registry:2
docker compose up --build -d --wait
docker compose push frontend backend
docker build --build-arg VERSION=2.0.0 -t localhost:5001/ssed-frontend:2.0.0 frontend
docker push localhost:5001/ssed-frontend:2.0.0
curl -fsS http://127.0.0.1/health
```

Multipass ssed-vm uses 10.97.0.242. Windows localhost port 22222 already forwards SSH. The WSL user SSH config has this assignment-specific entry. Confirm the address and server key before reuse.

```sshconfig
Host 127.0.0.2
    HostName 127.0.0.1
    Port 22222
    HostKeyAlias 10.97.0.242
    IdentitiesOnly yes
```

The reverse tunnel makes the host registry available on the VM loopback for pulls. UFW on the VM denies incoming connections by default and allows TCP 22 and 80. Only Nginx publishes a port. Keep the web tunnel running for verify.env.

```bash
vm=(ssh -i ~/.ssh/ssed_vm ubuntu@127.0.0.2)
"${vm[@]}" 'mkdir -p ssed'
tar cf - .env.example setup-env.sh backend/db/init.sql docker-compose.yml | "${vm[@]}" 'cd ssed && tar xf -'
"${vm[@]}" 'cd ssed && if [ ! -f .env ]; then bash setup-env.sh && echo WEB_BIND=0.0.0.0 >> .env; fi'
ssh -o ExitOnForwardFailure=yes -R 127.0.0.1:5001:127.0.0.1:5001 -i ~/.ssh/ssed_vm ubuntu@127.0.0.2 'cd ssed && docker compose pull && docker compose up --no-build -d --wait'
ssh -fNT -o ExitOnForwardFailure=yes -L 127.0.0.2:8080:127.0.0.1:80 -i ~/.ssh/ssed_vm ubuntu@127.0.0.2
```

The tunnel check measures the local forwarding address. See evidence/windows-vm.log for independent direct tests from Windows on 22, 80, 3000, 3100, 3001, 5432 and 6379. The original 3000 probe hit an unrelated listener on WSL. The verifier profile follows the actual API port.

## Infrastructure and monitoring

```bash
terraform -chdir=terraform init
terraform -chdir=terraform validate
terraform -chdir=terraform plan
terraform -chdir=terraform apply
terraform -chdir=terraform plan -detailed-exitcode
minikube start --driver=docker
for image in localhost:5001/ssed-frontend:{1.0.0,2.0.0} localhost:5001/ssed-backend:1.0.0 postgres:16-alpine redis:7-alpine; do
  minikube image load "$image"
done
bash deploy-k8s.sh
helm lint --strict helm/ssed-makeup
docker compose --env-file .env -p taskflow-monitor -f monitoring/compose.yml up -d
```

Use one Helm release per fresh namespace because the internal DNS names are fixed. The verifier creates a sandbox and removes it. The static deployment stays in taskflow. See evidence/history.log for a separate live release with the served version checked after each operation.

Open [Grafana](http://127.0.0.1:3300/d/taskflow/taskflow-operations) with admin and the generated GRAFANA_PASS. [Prometheus](http://127.0.0.1:9090/targets) should show three healthy jobs. The incident used a short Compose backend stop, followed by start and an HTTP health check. No external notification integration was configured.

## Verification

The full run uses live infrastructure. Set TF_EXPECT_DESTROYED=false after provisioning. Confirm the kubectl context is Minikube and taskflow contains only this assignment. The destructive checks replace one frontend Pod and exercise an isolated Helm lifecycle.

```bash
bash verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml
terraform -chdir=terraform destroy -no-color 2>&1 | tee terraform/destroy.log
```

After teardown set TF_EXPECT_DESTROYED=true. Running Lab 3 in this mode skips TC3.5 by design and verifies empty state plus the destroy log in TC3.6. The Windows copy of verify.sh used CRLF. The run used a temporary LF copy compared byte-for-byte with the Git blob before execution. A fresh checkout uses LF via .gitattributes.

## Fork CD workflow

The original mock supplied no workflow. The [TaskFlow CD workflow](https://github.com/AbhishekTripathi2005/SSED-ESE-Mock/actions/workflows/cd.yml) runs manually on the personal fork's main branch. The publish option requires the repository secret DOCKERHUB_TOKEN with Docker Hub write access. It pushes a unique tag per run and attempt. The verify-existing option tests 1.0.0 and skips publication.

A separate runner uses docker-compose.deploy.yml to pull the selected images and test the stack on loopback port 8080. The storage test replaces the disposable containers and checks that a task survives while the Redis cache starts empty. Cleanup removes the runner's test volumes. The local lab and VM are independent of this temporary deployment.

The [mock submission](https://github.com/atindeRR/SSED-ESE-Mock/pull/39) retains the existing title and links the PDF. The exam declaration is included for student review. No Moodle submission is made by this workflow.
