$ErrorActionPreference = 'Stop'
$name = 'taskflow-local-registry'
$existing = docker ps -a --filter "name=^/$name$" --format '{{.ID}}'
if ($existing) {
  docker start $name | Out-Null
} else {
  docker run -d -p 5001:5000 --name $name --restart unless-stopped registry:2 | Out-Null
}
docker ps --filter "name=$name"
