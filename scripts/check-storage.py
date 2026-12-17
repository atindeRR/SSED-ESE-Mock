"""Run only against an isolated Compose test deployment."""
import json
import os
import secrets
import subprocess
from urllib.request import Request, urlopen

base = "http://127.0.0.1:" + os.getenv("WEB_PORT", "8080") + "/api/"
headers = {"Content-Type": "application/json"}


def api(path, payload=None, method=None):
    data = json.dumps(payload).encode() if payload is not None else None
    with urlopen(Request(base + path, data, headers, method=method), timeout=10) as response:
        return json.load(response)


if not os.environ.get("COMPOSE_PROJECT_NAME", "").startswith("ssed-cd-"):
    raise SystemExit("Use an isolated ssed-cd- Compose project")

user = dict(name="CD test", email=secrets.token_hex(8) + "@example.invalid",
            password=secrets.token_hex(16))
api("auth/register", user)
headers["Authorization"] = "Bearer " + api("auth/login", user)["token"]
task = api("tasks", {"title": "Check persistence"})["task"]
assert api("tasks")["source"] == "postgres"
assert api("tasks")["source"] == "redis-cache"
print("Redis cache hit after PostgreSQL read", flush=True)
subprocess.run(["docker", "compose", "up", "-d", "--wait", "--wait-timeout", "100",
                "--force-recreate", "--renew-anon-volumes", "--no-build"], check=True)
result = api("tasks")
assert result["source"] == "postgres" and result["tasks"][0]["id"] == task["id"]
print("PostgreSQL task survived container replacement")
api("tasks/" + str(task["id"]), method="DELETE")
assert not api("tasks")["tasks"]
print("Task deletion and cache invalidation passed")
