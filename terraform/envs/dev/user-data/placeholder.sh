#!/bin/bash
# Step 1 placeholder workload: a tiny HTTP service on port 8080 so the load
# balancer has something to health-check. Uses only what ships in the stock
# RHEL 9 AMI, because the servers have no internet access.
# Replaced in step 2 by the real app container run through Podman + Quadlet.
set -euo pipefail

IMDS=http://169.254.169.254/latest
TOKEN=$(curl -sS -X PUT "$IMDS/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
md() { curl -sS -H "X-aws-ec2-metadata-token: $TOKEN" "$IMDS/meta-data/$1"; }

mkdir -p /opt/placeholder
cat > /opt/placeholder/info.json <<EOF
{"stage": "step-1-placeholder", "instance_id": "$(md instance-id)", "ami_id": "$(md ami-id)", "az": "$(md placement/availability-zone)"}
EOF

cat > /opt/placeholder/server.py <<'EOF'
from http.server import BaseHTTPRequestHandler, HTTPServer

with open("/opt/placeholder/info.json", "rb") as f:
    INFO = f.read()


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            body = b'{"status": "ok"}\n'
        elif self.path in ("/", "/version"):
            body = INFO
        else:
            self.send_response(404)
            self.end_headers()
            return
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt, *args):
        print(fmt % args, flush=True)


HTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
EOF

cat > /etc/systemd/system/placeholder.service <<'EOF'
[Unit]
Description=Step 1 placeholder web service
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=/usr/bin/python3 /opt/placeholder/server.py
DynamicUser=yes
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

# The stock AMI normally has firewalld off; open the port only if it's running.
if systemctl is-active --quiet firewalld; then
  firewall-cmd --permanent --add-port=8080/tcp
  firewall-cmd --reload
fi

systemctl daemon-reload
systemctl enable --now placeholder.service
