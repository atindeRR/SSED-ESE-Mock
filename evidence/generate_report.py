import base64
import json
from pathlib import Path

ROOT = Path(r"d:\Desktop\dev_endsem")
REPORT_JSON = ROOT / "report.json"
OUT_HTML = ROOT / "evidence" / "TaskFlow-DevOps-Practical-Report.html"


def img_b64(rel_path: str) -> str:
    p = ROOT / rel_path
    if not p.exists():
        return ""
    data = base64.b64encode(p.read_bytes()).decode("ascii")
    return f"data:image/png;base64,{data}"


def load_summary():
    if not REPORT_JSON.exists():
        return None
    return json.loads(REPORT_JSON.read_text(encoding="utf-8"))


def main():
    summary = load_summary()
    ui_img = img_b64("evidence/screenshots/lab1-taskflow-ui.png")
    targets_img = img_b64("evidence/screenshots/lab6-prometheus-targets.png")
    alerts_img = img_b64("evidence/screenshots/lab6-prometheus-alerts.png")

    tc_rows = ""
    if summary and "tests" in summary:
        for t in summary["tests"]:
            status = t.get("status", "")
            cls = "badge-pass" if status == "PASS" else ("badge-fail" if status == "FAIL" else "badge-skip")
            tc_rows += (
                f"<tr><td><code>{t.get('id','')}</code></td>"
                f"<td>{t.get('suite','')}</td>"
                f"<td><span class='{cls}'>{status}</span></td>"
                f"<td>{t.get('points',0)}/{t.get('max_points',0)}</td>"
                f"<td>{t.get('name','')}</td></tr>\n"
            )

    html = f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8" />
<title>AI316B DevOps Practical Submission — TaskFlow</title>
<style>
  @page {{
    size: A4;
    margin: 18mm 16mm 18mm 16mm;
  }}
  * {{ box-sizing: border-box; }}
  body {{
    font-family: "Segoe UI", Roboto, Arial, sans-serif;
    color: #1e293b;
    line-height: 1.5;
    font-size: 10.5pt;
    margin: 0;
  }}
  .cover {{
    page-break-after: always;
    border: 2px solid #0f172a;
    padding: 36px 32px;
    min-height: 245mm;
    display: flex;
    flex-direction: column;
    justify-content: space-between;
  }}
  .cover-top {{ border-bottom: 3px solid #2563eb; padding-bottom: 18px; }}
  .course-tag {{
    display: inline-block;
    background: #eff6ff;
    color: #1d4ed8;
    font-weight: 700;
    padding: 4px 12px;
    border-radius: 4px;
    font-size: 9.5pt;
    letter-spacing: 0.5px;
  }}
  h1.cover-title {{
    font-size: 24pt;
    color: #0f172a;
    margin: 14px 0 8px 0;
    line-height: 1.2;
  }}
  .cover-sub {{ font-size: 12pt; color: #475569; margin: 0; }}
  .meta-table {{ width: 100%; border-collapse: collapse; margin: 24px 0; }}
  .meta-table td {{
    padding: 9px 12px;
    border: 1px solid #cbd5e1;
    font-size: 10pt;
  }}
  .meta-table td:first-child {{
    width: 34%;
    background: #f8fafc;
    font-weight: 600;
    color: #0f172a;
  }}
  .cover-footer {{
    border-top: 1px solid #cbd5e1;
    padding-top: 12px;
    font-size: 9.5pt;
    color: #64748b;
  }}
  h2 {{
    color: #0f172a;
    border-bottom: 2px solid #2563eb;
    padding-bottom: 4px;
    margin-top: 22px;
    font-size: 14pt;
    page-break-after: avoid;
  }}
  h3 {{
    color: #1e40af;
    margin-top: 14px;
    margin-bottom: 6px;
    font-size: 11.5pt;
    page-break-after: avoid;
  }}
  table {{
    width: 100%;
    border-collapse: collapse;
    margin: 10px 0 14px 0;
    font-size: 9.2pt;
    page-break-inside: avoid;
  }}
  th, td {{
    border: 1px solid #cbd5e1;
    padding: 6px 8px;
    text-align: left;
    vertical-align: top;
  }}
  th {{ background: #f1f5f9; font-weight: 700; color: #0f172a; }}
  pre, code {{
    font-family: Consolas, "Courier New", monospace;
    font-size: 8.8pt;
  }}
  pre {{
    background: #0f172a;
    color: #e2e8f0;
    padding: 10px 12px;
    border-radius: 5px;
    overflow-x: auto;
    white-space: pre-wrap;
    word-break: break-word;
    page-break-inside: avoid;
  }}
  code {{
    background: #f1f5f9;
    color: #0f172a;
    padding: 1px 4px;
    border-radius: 3px;
  }}
  pre code {{ background: transparent; color: inherit; padding: 0; }}
  .qa-box {{
    background: #f8fafc;
    border-left: 4px solid #2563eb;
    padding: 10px 12px;
    margin: 10px 0;
    page-break-inside: avoid;
  }}
  .figure {{
    border: 1px solid #cbd5e1;
    padding: 8px;
    margin: 12px 0;
    text-align: center;
    background: #ffffff;
    page-break-inside: avoid;
  }}
  .figure img {{
    max-width: 100%;
    max-height: 95mm;
    border: 1px solid #e2e8f0;
  }}
  .caption {{
    font-size: 9pt;
    color: #475569;
    margin-top: 6px;
    font-style: italic;
  }}
  .badge-pass {{ background: #dcfce7; color: #166534; padding: 2px 6px; border-radius: 3px; font-weight: 700; }}
  .badge-fail {{ background: #fee2e2; color: #991b1b; padding: 2px 6px; border-radius: 3px; font-weight: 700; }}
  .badge-skip {{ background: #fef9c3; color: #854d0e; padding: 2px 6px; border-radius: 3px; font-weight: 700; }}
  .section-break {{ page-break-before: always; }}
</style>
</head>
<body>

<!-- COVER PAGE -->
<div class="cover">
  <div>
    <div class="cover-top">
      <span class="course-tag">AI316B &bull; SOFTWARE SYSTEM ENGINEERING AND DEVOPS</span>
      <h1 class="cover-title">End-to-End DevOps Deployment &amp; Observability Practical</h1>
      <p class="cover-sub">TaskFlow (React + Express + PostgreSQL + Redis) &mdash; Labs 1 to 6 Implementation &amp; Verification Report</p>
    </div>

    <table class="meta-table">
      <tr><td>Course</td><td>AI316B &ndash; Software System Engineering and DevOps (B.Tech, 5th Semester)</td></tr>
      <tr><td>Application</td><td>TaskFlow (React + Vite, Express.js, PostgreSQL 16, Redis 7)</td></tr>
      <tr><td>Student Name</td><td>[Fill Student Name]</td></tr>
      <tr><td>Roll / Reg. Number</td><td>[Fill Roll Number / Registration Number]</td></tr>
      <tr><td>Branch &amp; Section</td><td>[Fill Branch &amp; Section]</td></tr>
      <tr><td>GitHub Repository</td><td>https://github.com/Shivam2428/SSED-ESE-Mock (based on atindeRR/SSED-ESE-Mock)</td></tr>
      <tr><td>Execution Environment</td><td>Windows 11 + Docker Desktop 29.7.2 + Git Bash + Terraform v1.10.5 + Minikube v1.39.0 + Helm v3.17.2</td></tr>
      <tr><td>Submission Date</td><td>December 17, 2026</td></tr>
    </table>
  </div>

  <div class="cover-footer">
    <strong>Verification Scope:</strong> All commands, configuration files, screenshots, and automated test results in this report were executed and collected directly from the local environment using <code>./verify.sh</code>.
  </div>
</div>

<!-- 2. PROJECT OVERVIEW -->
<h2>1. Project Overview &amp; Architecture</h2>
<p>
  <strong>TaskFlow</strong> is a full-stack task management application composed of a React/Vite frontend served by Nginx, an Express.js REST API backend (listening on internal port <code>3000</code>, exposing <code>/api/*</code>, <code>/health</code>, and <code>/metrics</code>), a PostgreSQL 16 database initialized with <code>backend/db/init.sql</code>, and a Redis 7 cache.
</p>
<div class="figure">
  <svg width="660" height="170" viewBox="0 0 660 170" xmlns="http://www.w3.org/2000/svg">
    <rect x="10" y="55" width="110" height="55" rx="6" fill="#eff6ff" stroke="#2563eb" stroke-width="1.5"/>
    <text x="65" y="79" text-anchor="middle" font-size="11" font-weight="bold" fill="#0f172a">Client Browser</text>
    <text x="65" y="96" text-anchor="middle" font-size="9.5" fill="#475569">localhost:80 / 30080</text>

    <line x1="120" y1="82" x2="155" y2="82" stroke="#334155" stroke-width="1.5" marker-end="url(#arr)"/>

    <rect x="155" y="48" width="130" height="68" rx="6" fill="#ecfeff" stroke="#0891b2" stroke-width="1.5"/>
    <text x="220" y="73" text-anchor="middle" font-size="11" font-weight="bold" fill="#0f172a">Nginx + React UI</text>
    <text x="220" y="90" text-anchor="middle" font-size="9" fill="#475569">/api/ &amp; /health proxy</text>
    <text x="220" y="104" text-anchor="middle" font-size="9" fill="#475569">Port 80 (Exposed)</text>

    <line x1="285" y1="82" x2="320" y2="82" stroke="#334155" stroke-width="1.5" marker-end="url(#arr)"/>

    <rect x="320" y="48" width="140" height="68" rx="6" fill="#f0fdf4" stroke="#16a34a" stroke-width="1.5"/>
    <text x="390" y="73" text-anchor="middle" font-size="11" font-weight="bold" fill="#0f172a">Express Backend</text>
    <text x="390" y="90" text-anchor="middle" font-size="9" fill="#475569">Port 3000 (Internal)</text>
    <text x="390" y="104" text-anchor="middle" font-size="9" fill="#475569">/metrics &rarr; Prometheus</text>

    <line x1="460" y1="68" x2="505" y2="42" stroke="#334155" stroke-width="1.5" marker-end="url(#arr)"/>
    <line x1="460" y1="96" x2="505" y2="122" stroke="#334155" stroke-width="1.5" marker-end="url(#arr)"/>

    <rect x="505" y="15" width="140" height="50" rx="6" fill="#fef3c7" stroke="#d97706" stroke-width="1.5"/>
    <text x="575" y="37" text-anchor="middle" font-size="11" font-weight="bold" fill="#0f172a">PostgreSQL 16</text>
    <text x="575" y="53" text-anchor="middle" font-size="9" fill="#475569">Port 5432 (Internal)</text>

    <rect x="505" y="98" width="140" height="50" rx="6" fill="#fce7f3" stroke="#db2777" stroke-width="1.5"/>
    <text x="575" y="120" text-anchor="middle" font-size="11" font-weight="bold" fill="#0f172a">Redis 7</text>
    <text x="575" y="136" text-anchor="middle" font-size="9" fill="#475569">Port 6379 (Internal)</text>

    <defs>
      <marker id="arr" markerWidth="8" markerHeight="8" refX="6" refY="3" orient="auto">
        <path d="M0,0 L0,6 L6,3 z" fill="#334155"/>
      </marker>
    </defs>
  </svg>
  <div class="caption">Figure 1: TaskFlow Multi-Tier Architecture across Docker Compose, Kubernetes/Helm, and Prometheus/Grafana Observability</div>
</div>

<!-- LAB 1 -->
<h2>2. Lab 1 &mdash; Multi-Container Networking &amp; Nginx Reverse Proxy</h2>
<p><strong>Objective:</strong> Containerize TaskFlow with pinned base images, isolate internal traffic on a custom bridge network (<code>app-net</code>), and expose only Nginx on port <code>80</code>.</p>
<ul>
  <li><strong>Dockerfiles:</strong> Multi-stage <code>frontend/Dockerfile</code> (<code>node:20.18.1-alpine</code> &rarr; <code>nginx:1.27-alpine</code>) and <code>backend/Dockerfile</code> (<code>node:20.18.1-alpine</code>, <code>npm install</code>, port <code>3000</code>).</li>
  <li><strong>Nginx:</strong> <code>frontend/nginx.conf</code> proxies <code>/api/</code> and <code>/health</code> to <code>http://backend:3000</code> with <code>Host</code>, <code>X-Real-IP</code>, <code>X-Forwarded-For</code>, and <code>X-Forwarded-Proto</code>.</li>
  <li><strong>Verification:</strong> Standalone Lab 1 verification passed <strong>9/9 (18/18 pts, 100%)</strong>.</li>
</ul>
<div class="figure">
  <img src="{ui_img}" alt="TaskFlow UI via Nginx" />
  <div class="caption">Figure 2: TaskFlow Frontend served through Nginx Reverse Proxy at http://127.0.0.1:80</div>
</div>
<div class="qa-box">
  <strong>Conceptual Q1: Why is a user-defined bridge network preferred over the default bridge network?</strong><br/>
  A user-defined bridge network provides automatic embedded DNS resolution by container/service name (e.g., <code>backend:3000</code>, <code>postgres:5432</code>), better network isolation from unrelated containers, and dynamic attach/detach support without container restarts.
</div>
<div class="qa-box">
  <strong>Conceptual Q2: How does Nginx act as a reverse proxy, and why are client headers forwarded?</strong><br/>
  Nginx terminates external HTTP requests on port 80, serves static React assets, and forwards API requests internally to <code>backend:3000</code>. Forwarding <code>Host</code>, <code>X-Real-IP</code>, <code>X-Forwarded-For</code>, and <code>X-Forwarded-Proto</code> preserves the original client IP, hostname, and protocol for backend logging, rate limiting, and redirects.
</div>

<!-- LAB 2 -->
<h2 class="section-break">3. Lab 2 &mdash; Container Image Publishing &amp; Local VM Deployment</h2>
<p><strong>Objective:</strong> Publish versioned OCI images to a local registry (<code>localhost:5000</code>) and deploy to an isolated Linux VM.</p>
<ul>
  <li><strong>Local Registry:</strong> Started <code>local-registry</code> (<code>registry:2</code>) on port <code>5000</code>.</li>
  <li><strong>Published Images:</strong> Built and pushed <code>localhost:5000/ssed-frontend:1.0.0</code>, <code>localhost:5000/ssed-frontend:2.0.0</code>, and <code>localhost:5000/ssed-backend:1.0.0</code>.</li>
  <li><strong>Status &amp; Blocker:</strong> Registry checks <code>TC2.1</code> and <code>TC2.2</code> passed (5/5 pts). VM tests <code>TC2.3&ndash;TC2.5</code> are <strong>SKIPPED</strong> because Multipass/VirtualBox installation on Windows 11 requires Administrator UAC elevation.</li>
</ul>
<div class="qa-box">
  <strong>Written Question: End-to-end steps to move a locally built image to a running state on a remote VM:</strong><br/>
  (1) Build and tag the image with a semantic version (<code>docker build -t &lt;registry&gt;/app:1.0.0 .</code>); (2) Push to the accessible registry (<code>docker push</code>); (3) Configure the VM's Docker daemon (e.g., <code>insecure-registries</code> if HTTP) and firewall (<code>ufw allow OpenSSH</code>, <code>ufw allow 80/tcp</code>); (4) SSH into the VM, pull the image, and run it in detached mode with environment variables/secrets and only port 80 published.
</div>

<!-- LAB 3 -->
<h2>4. Lab 3 &mdash; Terraform Infrastructure as Code</h2>
<p><strong>Objective:</strong> Provision, validate idempotency, modify, and cleanly destroy TaskFlow Docker infrastructure declaratively using Terraform (<code>./terraform</code>).</p>
<ul>
  <li><strong>Configuration:</strong> <code>providers.tf</code> (<code>kreuzwerker/docker ~> 3.0</code>), <code>variables.tf</code>, <code>main.tf</code> (<code>docker_network</code>, <code>docker_image</code>, <code>docker_container</code> with labels), and <code>outputs.tf</code> (<code>app_url</code>).</li>
  <li><strong>Lifecycle Executed:</strong> <code>terraform fmt -recursive</code>, <code>init</code>, <code>validate</code>, <code>plan</code>, <code>apply</code>, idempotency check (<code>plan -detailed-exitcode</code> returned <code>0</code>), label update + re-apply, and <code>terraform destroy</code> logged to <code>terraform/destroy.log</code> (<code>TF_EXPECT_DESTROYED=true</code>).</li>
  <li><strong>Verification:</strong> 5/5 active checks PASS (12/15 pts; <code>TC3.5</code> skipped post-destroy).</li>
</ul>
<div class="qa-box">
  <strong>Conceptual Q1 &amp; Q2: Declarative IaC, State, and Lifecycle Stages:</strong><br/>
  Terraform lets operators declare desired end-state in HCL; <strong>providers</strong> translate HCL into API calls (e.g., Docker Engine), and the <strong>state file</strong> maps HCL resources to real-world IDs for drift detection. During <code>init</code>, plugins are downloaded; <code>plan</code> computes the diff; <code>apply</code> executes changes; <code>destroy</code> tears down tracked resources.
</div>

<!-- LAB 4 -->
<h2>5. Lab 4 &mdash; Kubernetes Deployment, Service &amp; Self-Healing</h2>
<p><strong>Objective:</strong> Deploy TaskFlow to Minikube (<code>v1.39.0</code>) with 3 frontend replicas and verify Pod self-healing.</p>
<ul>
  <li><strong>Manifests (<code>./k8s</code>):</strong> <code>frontend-deployment.yaml</code> (<code>ssed-frontend</code>, 3 replicas), <code>frontend-service.yaml</code> (<code>ssed-frontend-svc</code>, NodePort <code>30080</code>), <code>backend-deployment.yaml</code>, <code>backend-service.yaml</code> (<code>ssed-backend-svc</code>), and <code>datastore.yaml</code> (PostgreSQL + Redis).</li>
  <li><strong>Verification:</strong> <strong>7/7 PASS (20/20 pts, 100%)</strong>, including chaos Pod deletion (<code>TC4.6</code>) recovering 3 ready replicas in 8s.</li>
</ul>
<div class="qa-box">
  <strong>Written Question: Key Kubernetes Manifest Fields:</strong><br/>
  <code>apiVersion</code> specifies the API schema; <code>kind</code> defines the object type; <code>metadata</code> holds name/labels; <code>spec</code> declares desired state; <code>replicas</code> sets Pod count; <code>selector</code> matches Pod labels; <code>template</code> defines Pod spec; Service <code>type</code> controls exposure (<code>ClusterIP</code>/<code>NodePort</code>); <code>port</code> is the Service port; <code>targetPort</code> is the container port.
</div>

<!-- LAB 5 -->
<h2 class="section-break">6. Lab 5 &mdash; Helm Chart &amp; Release Lifecycle</h2>
<p><strong>Objective:</strong> Package TaskFlow into <code>./helm/ssed-makeup</code> and execute install, upgrade, rollback, and uninstall.</p>
<ul>
  <li><strong>Templating:</strong> Parameterized <code>{{ .Values.image.tag }}</code>, <code>{{ .Values.replicaCount }}</code>, and <code>{{ .Values.service.port }}</code> without hardcoded namespaces. Passed <code>helm lint --strict ./helm/ssed-makeup</code>.</li>
  <li><strong>Lifecycle:</strong> Installed v1.0.0 (Revision 1) &rarr; Upgraded to v2.0.0 (Revision 2) &rarr; Rolled back to Revision 1 (creating monotonic <strong>Revision 3</strong>) &rarr; Uninstalled with 0 orphaned resources.</li>
  <li><strong>Verification:</strong> <strong>6/6 PASS (18/18 pts, 100%)</strong>.</li>
</ul>
<div class="qa-box">
  <strong>Written Question: Helm Lifecycle &amp; Revision Numbering:</strong><br/>
  <code>helm install</code> creates Revision 1; <code>helm upgrade</code> applies diffs and creates Revision 2; <code>helm rollback</code> restores a prior manifest snapshot while incrementing the revision number monotonically (creating Revision 3 rather than overwriting Revision 1); <code>helm uninstall</code> removes all tracked resources and release metadata.
</div>

<!-- LAB 6 -->
<h2>7. Lab 6 &mdash; Prometheus, Grafana &amp; Observability</h2>
<p><strong>Objective:</strong> Deploy Prometheus (<code>9090</code>), Grafana (<code>3000</code>), Node Exporter (<code>9100</code>), and cAdvisor (<code>8085</code>) to monitor TaskFlow.</p>
<ul>
  <li><strong>Prometheus &amp; Alerts:</strong> Scrapes 4 UP targets (<code>taskflow-backend</code>, <code>node-exporter</code>, <code>cadvisor</code>, <code>prometheus</code>) and evaluates 3 rules in <code>monitoring/alerts.yml</code> (<code>HighRequestLatency</code>, <code>TaskFlowBackendDown</code>, <code>HighHttp5xxErrorRate</code>).</li>
  <li><strong>Grafana:</strong> Provisioned Prometheus datasource (<code>prometheus-ds</code>) and a 4-panel dashboard (Throughput, p95 Latency, 5xx Error Rate, Host CPU &amp; Memory).</li>
  <li><strong>Incident Simulation:</strong> Stopped <code>dev_endsem-backend-1</code>, observed <code>TaskFlowBackendDown</code> enter <code>pending</code>, and restored the container with all 4 targets returning to <code>up</code>.</li>
  <li><strong>Verification:</strong> <strong>5/5 PASS (17/17 pts, 100%)</strong>.</li>
</ul>
<div class="figure">
  <img src="{targets_img}" alt="Prometheus Targets" />
  <div class="caption">Figure 3: Prometheus Targets UI showing all 4 targets UP (cadvisor, node-exporter, prometheus, taskflow-backend)</div>
</div>
<div class="figure">
  <img src="{alerts_img}" alt="Prometheus Alerts" />
  <div class="caption">Figure 4: Prometheus Alert Rules configured in monitoring/alerts.yml</div>
</div>
<div class="qa-box">
  <strong>Conceptual Q1 &amp; Q2: Prometheus vs. Grafana &amp; Incident Triage:</strong><br/>
  <strong>Prometheus</strong> scrapes, stores (TSDB), queries (PromQL), and evaluates alerting rules on time-series metrics. <strong>Grafana</strong> visualizes those metrics via dashboards. Together, metrics capture telemetry, alerts detect threshold breaches, and dashboards correlate throughput, latency, errors, and resource usage for root-cause diagnosis.
</div>

<!-- AUTOMATED VERIFICATION -->
<h2 class="section-break">8. Automated Verification Summary (<code>verify.sh</code>)</h2>
<p>
  Full suite command: <code>./verify.sh -c verify.env --suite all --allow-destructive --strict --json report.json --junit junit.xml -v</code><br/>
  <strong>Scorecard:</strong> 33 Passed | 1 Failed (<code>TC1.7</code> due to Lab 6 Grafana legitimately binding host port 3000; Lab 1 passes 9/9 standalone) | 4 Skipped (<code>TC2.3&ndash;2.5</code> pending Multipass VM; <code>TC3.5</code> skipped post-destroy) &mdash; <strong>89 / 100 points</strong>.
</p>
<table>
  <thead><tr><th>ID</th><th>Suite</th><th>Status</th><th>Score</th><th>Description</th></tr></thead>
  <tbody>
    {tc_rows}
  </tbody>
</table>

<h2>9. Declaration</h2>
<p>
  I hereby declare that the DevOps configurations, deployments, verification outputs, and evidence presented in this report were genuinely implemented and executed by me in my local environment for the AI316B Software System Engineering and DevOps practical examination.
</p>

</body>
</html>
"""
    OUT_HTML.write_text(html, encoding="utf-8")
    print(f"Wrote {OUT_HTML}")


if __name__ == "__main__":
    main()
