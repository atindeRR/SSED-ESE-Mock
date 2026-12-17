param(
  [ValidateSet('1.0.0', '2.0.0')]
  [string]$Tag = '1.0.0',
  [string]$Registry = 'localhost:5001',
  [string]$BackendUpstream = 'backend:3000'
)
$ErrorActionPreference = 'Stop'
docker build -t "$Registry/ssed-backend:$Tag" ./backend
docker build --build-arg BACKEND_UPSTREAM=$BackendUpstream --build-arg APP_RELEASE=$Tag -t "$Registry/ssed-frontend:$Tag" ./frontend
