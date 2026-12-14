#!/bin/bash
# Runs on the Packer build instance as root, as ONE script, because the STIG
# removes passwordless sudo. Steps:
#   1. install OpenSCAP and Red Hat's SCAP Security Guide
#   2. apply the DISA STIG profile (oscap --remediate)
#   3. apply this project's documented exceptions
#   4. scan again and write the results the app shows at /compliance
#   5. fail the build if the score is below STIG_THRESHOLD
#   6. clean up so each server boots fresh
set -uo pipefail

PROFILE=xccdf_org.ssgproject.content_profile_stig
DS=/usr/share/xml/scap/ssg/content/ssg-rhel9-ds.xml
OUT=/var/lib/compliance
THRESHOLD=${STIG_THRESHOLD:-80}

log() { echo "[harden] $(date -u +%H:%M:%S) $*"; }

# 1. Tools
log "Installing OpenSCAP and SCAP Security Guide"
dnf -y install openscap-scanner scap-security-guide || exit 1
mkdir -p "$OUT"

# 2. Remediate. oscap exits 2 when some rules still fail; that is expected.
log "Applying the STIG profile (this takes 15-30 minutes)"
oscap xccdf eval --profile "$PROFILE" --remediate \
  --results "$OUT/remediation-results.xml" "$DS" > "$OUT/remediation.log" 2>&1
log "Remediation finished (oscap exit code $?)"

# 3. Documented exceptions: STIG settings this platform deliberately changes.
cat > "$OUT/exceptions.txt" <<'EXC'
fapolicyd disabled: it blocks the AWS CLI and CloudWatch agent (installed outside Red Hat repositories) and container processes; compensated by SELinux enforcing and no inbound access except the app port from the load balancer.
firewalld enabled with 8080/tcp open: the app port, also limited by the security group to the load balancer only.
EXC
log "Applying exceptions"
systemctl disable fapolicyd 2>/dev/null || true
firewall-offline-cmd --add-port=8080/tcp || exit 1
systemctl enable firewalld || exit 1

# 4. Fresh scan of the final state (exceptions included).
log "Scanning the final image"
oscap xccdf eval --profile "$PROFILE" \
  --results "$OUT/results.xml" --report "$OUT/report.html" "$DS" > "$OUT/scan.log" 2>&1
log "Scan finished (oscap exit code $?)"

python3 /tmp/oscap-summary.py "$OUT/results.xml" "$THRESHOLD" "$OUT/exceptions.txt" > "$OUT/results.json" || exit 1
cat "$OUT/results.json"
chmod 0755 "$OUT"
chmod 0644 "$OUT"/*

# 5. Gate
SCORE=$(python3 -c "import json; print(json.load(open('$OUT/results.json'))['score'])")
if python3 -c "import sys; sys.exit(0 if float('$SCORE') >= float('$THRESHOLD') else 1)"; then
  log "PASS: STIG score $SCORE >= threshold $THRESHOLD"
else
  log "FAIL: STIG score $SCORE < threshold $THRESHOLD. No AMI will be created."
  tail -40 "$OUT/scan.log"
  exit 1
fi

# 6. Cleanup
rm -f "$OUT/remediation-results.xml" /tmp/oscap-summary.py
dnf clean all
cloud-init clean --logs
log "Done"
