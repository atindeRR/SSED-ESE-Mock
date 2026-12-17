Manual Terminal Screenshots Needed for Lab 5 (Helm):
1. helm lint --strict ./helm/ssed-makeup
2. helm history ssed-release -n <namespace> showing Revisions 1, 2, and 3 (Rollback to 1)
3. ./verify.sh -c verify.env --suite lab5 --allow-destructive -v (6/6 PASS, 18/18 points)
