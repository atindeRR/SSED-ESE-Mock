$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath '.env') {
  throw '.env already exists; edit it manually rather than overwriting local credentials.'
}
$jwtSecret = [Convert]::ToBase64String([Security.Cryptography.RandomNumberGenerator]::GetBytes(48))
$dbPassword = [Convert]::ToBase64String([Security.Cryptography.RandomNumberGenerator]::GetBytes(24))
@"
POSTGRES_DB=taskflow
POSTGRES_USER=taskflow_user
POSTGRES_PASSWORD=$dbPassword
DATABASE_URL=postgresql://taskflow_user:$dbPassword@postgres:5432/taskflow
REDIS_URL=redis://redis:6379
JWT_SECRET=$jwtSecret
GRAFANA_USER=admin
GRAFANA_PASS=admin
"@ | Set-Content -LiteralPath '.env' -Encoding ascii
Write-Host 'Created .env with locally generated database and JWT secrets.'
