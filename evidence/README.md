# TaskFlow verification evidence

| Lab | Evidence |
| --- | --- |
| 1 · Compose and Nginx | [TaskFlow UI behind Nginx](lab1-taskflow.jpg) |
| 2 · Ubuntu VM | [TaskFlow on the VM](lab2-ubuntu-vm.jpg), [guest containers and firewall](lab2-vm-runtime.txt) |
| 3 · Terraform | [Health endpoint](lab3-terraform-health.jpg), [state and zero-drift results](lab3-terraform-lifecycle.txt), [destroy log](../terraform/destroy.log), [post-teardown verification](lab3-post-teardown.txt) |
| 4 · Kubernetes | [Health via the Service](lab4-kubernetes-health.jpg), pod replacement and endpoint checks in the full report |
| 5 · Helm | [Version 2 login page](lab5-helm-upgrade.jpg), [version 1 after rollback](lab5-helm-rollback.jpg), [release history](lab5-helm-history.json), [uninstall check](lab5-helm-uninstall.txt) |
| 6 · Monitoring | [Grafana dashboard](lab6-grafana.jpg), [backend outage and recovery](lab6-backend-availability.jpg), [Prometheus firing alert](lab6-prometheus-firing.jpg), [alert API record](lab6-alert-firing.json) |

[Strict verification output](verification.txt) · [JSON report](verification.json) · [JUnit report](verification.xml)

The full strict run passed all 38 checks and scored 100/100. It checked Terraform with live resources. The separate post-teardown run confirmed the saved destroy log and empty state. The verifier skips the live drift test in teardown mode.
