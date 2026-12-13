"""Demo app: shows which version, server and image answered each request.

The app computes nothing itself. Every value comes from the platform:
  APP_VERSION, GIT_SHA       baked into the image by the app pipeline
  INSTANCE_ID, AMI_ID, AZ    written at boot by the server's user data
  compliance results         written onto the AMI by OpenSCAP (step 3)
"""
import json
import os
from html import escape
from pathlib import Path

from flask import Flask, Response, jsonify, send_file

app = Flask(__name__)

COMPLIANCE_DIR = Path(os.environ.get("COMPLIANCE_DIR", "/data/compliance"))
RESULTS_FILE = COMPLIANCE_DIR / "results.json"
REPORT_FILE = COMPLIANCE_DIR / "report.html"


def version_info():
    return {
        "app_version": os.environ.get("APP_VERSION", "dev"),
        "git_sha": os.environ.get("GIT_SHA", "unknown"),
        "instance_id": os.environ.get("INSTANCE_ID", "unknown"),
        "ami_id": os.environ.get("AMI_ID", "unknown"),
        "az": os.environ.get("AZ", "unknown"),
    }


def compliance_info():
    if not RESULTS_FILE.exists():
        return {"status": "not scanned", "detail": "This server's image has no OpenSCAP results yet (added in step 3)."}
    try:
        return json.loads(RESULTS_FILE.read_text())
    except (OSError, ValueError) as exc:
        return {"status": "unreadable", "detail": str(exc)}


@app.get("/health")
def health():
    return jsonify(status="ok")


@app.get("/version")
def version():
    return jsonify(version_info())


@app.get("/compliance")
def compliance():
    return jsonify(compliance_info())


@app.get("/compliance/report")
def compliance_report():
    if not REPORT_FILE.exists():
        return jsonify(status="not scanned"), 404
    return send_file(REPORT_FILE, mimetype="text/html")


@app.get("/")
def index():
    rows = {**version_info(), **{f"compliance_{k}": v for k, v in compliance_info().items()}}
    body = "".join(
        f"<tr><th>{escape(str(k))}</th><td>{escape(str(v))}</td></tr>" for k, v in rows.items()
    )
    html = f"""<!doctype html>
<html><head><meta charset="utf-8"><title>Hardened platform demo</title>
<style>
 body {{ font-family: system-ui, sans-serif; margin: 3rem auto; max-width: 42rem; color: #222; }}
 table {{ border-collapse: collapse; width: 100%; }}
 th, td {{ text-align: left; padding: .5rem .75rem; border-bottom: 1px solid #ddd; }}
 th {{ width: 40%; color: #555; font-weight: 500; }}
</style></head>
<body><h1>Hardened platform demo</h1>
<p>Refresh to see requests answered by different servers.</p>
<table>{body}</table></body></html>"""
    return Response(html, mimetype="text/html")
