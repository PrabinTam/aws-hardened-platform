"""Summarise an OpenSCAP XCCDF results file as JSON for the /compliance endpoint.

Usage: oscap-summary.py RESULTS_XML THRESHOLD EXCEPTIONS_TXT
"""
import json
import sys
import xml.etree.ElementTree as ET
from collections import Counter

NS = {"x": "http://checklists.nist.gov/xccdf/1.2"}


def main():
    results_xml, threshold, exceptions_file = sys.argv[1], float(sys.argv[2]), sys.argv[3]
    root = ET.parse(results_xml).getroot()
    test = root.find(".//x:TestResult", NS)
    if test is None:
        sys.exit("no TestResult element found")

    score_el = test.find("x:score", NS)
    score = round(float(score_el.text), 2) if score_el is not None else 0.0

    counts = Counter(rr.findtext("x:result", default="unknown", namespaces=NS)
                     for rr in test.findall("x:rule-result", NS))
    failed_rules = [rr.get("idref", "").replace("xccdf_org.ssgproject.content_rule_", "")
                    for rr in test.findall("x:rule-result", NS)
                    if rr.findtext("x:result", namespaces=NS) == "fail"]

    profile = test.find("x:profile", NS)
    try:
        with open(exceptions_file) as fh:
            exceptions = [line.strip() for line in fh if line.strip()]
    except OSError:
        exceptions = []

    print(json.dumps({
        "profile": "DISA STIG for Red Hat Enterprise Linux 9",
        "profile_id": profile.get("idref") if profile is not None else None,
        "score": score,
        "threshold": threshold,
        "passed": counts.get("pass", 0),
        "failed": counts.get("fail", 0),
        "not_applicable": counts.get("notapplicable", 0),
        "other": sum(v for k, v in counts.items() if k not in ("pass", "fail", "notapplicable", "notselected")),
        "scanned_at": test.get("end-time"),
        "exceptions": exceptions,
        "failed_rules": sorted(failed_rules),
    }, indent=2))


if __name__ == "__main__":
    main()
