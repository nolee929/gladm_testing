import html
import sys
import xml.etree.ElementTree as ET
from pathlib import Path


def collect_tests(suite_element, suite_name=""):
    current_name = suite_element.attrib.get("name", "Suite")
    full_name = f"{suite_name} / {current_name}" if suite_name else current_name

    tests = []
    for test_element in suite_element.findall("test"):
        status_element = test_element.find("status")
        status = status_element.attrib.get("status", "NOT RUN") if status_element is not None else "NOT RUN"
        elapsed = status_element.attrib.get("elapsed", "") if status_element is not None else ""
        tests.append({
            "suite": full_name,
            "name": test_element.attrib.get("name", "Unnamed test"),
            "status": status,
            "elapsed": elapsed,
        })

    for child_suite in suite_element.findall("suite"):
        tests.extend(collect_tests(child_suite, full_name))
    return tests


def main():
    project_root = Path(sys.argv[1]).resolve()
    by_suite = project_root / "results" / "by-suite"
    output_file = project_root / "results" / "index.html"

    suite_dirs = sorted((path for path in by_suite.iterdir() if path.is_dir()), key=lambda path: path.name)
    rows = []
    suite_links = []

    for suite_dir in suite_dirs:
        output_xml = suite_dir / "output.xml"
        if not output_xml.exists():
            continue

        root = ET.parse(output_xml).getroot()
        suite_element = root.find("suite")
        if suite_element is None:
            continue

        suite_name = suite_element.attrib.get("name", suite_dir.name)
        suite_tests = collect_tests(suite_element)
        suite_passed = sum(test["status"] == "PASS" for test in suite_tests)
        suite_failed = sum(test["status"] == "FAIL" for test in suite_tests)

        suite_links.append({
            "name": suite_name,
            "dir": suite_dir.name,
            "passed": suite_passed,
            "failed": suite_failed,
            "total": len(suite_tests),
        })
        rows.extend((dict(test, suite_dir=suite_dir.name) for test in suite_tests))

    total = len(rows)
    passed = sum(row["status"] == "PASS" for row in rows)
    failed = sum(row["status"] == "FAIL" for row in rows)
    skipped = sum(row["status"] not in ("PASS", "FAIL") for row in rows)

    suite_cards = "".join(
        f'''<tr>
            <td><a href="by-suite/{html.escape(item['dir'])}/report.html">{html.escape(item['name'])}</a></td>
            <td>{item['total']}</td>
            <td class="pass">{item['passed']}</td>
            <td class="fail">{item['failed']}</td>
            <td><a href="by-suite/{html.escape(item['dir'])}/log.html">Log</a></td>
        </tr>'''
        for item in suite_links
    )

    test_rows = "".join(
        f'''<tr>
            <td><span class="{html.escape(row['status'].lower())}">{html.escape(row['status'])}</span></td>
            <td>{html.escape(row['suite'])}</td>
            <td><a href="by-suite/{html.escape(row['suite_dir'])}/log.html">{html.escape(row['name'])}</a></td>
            <td>{html.escape(row['elapsed'])}</td>
        </tr>'''
        for row in rows
    )

    document = f'''<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>GLADM Test Results</title>
  <style>
    body {{ font-family: system-ui, sans-serif; margin: 24px; color: #172033; }}
    h1, h2 {{ margin-bottom: 12px; }}
    .summary {{ display: flex; gap: 12px; margin-bottom: 24px; }}
    .card {{ border: 1px solid #d9dee8; border-radius: 8px; padding: 12px 16px; min-width: 120px; }}
    table {{ border-collapse: collapse; width: 100%; margin-bottom: 28px; }}
    th, td {{ border-bottom: 1px solid #e5e8ef; padding: 8px 10px; text-align: left; }}
    th {{ background: #f5f7fa; }}
    .pass {{ color: #147d35; font-weight: 700; }}
    .fail {{ color: #ba1a1a; font-weight: 700; }}
    .skip {{ color: #8a6500; font-weight: 700; }}
    a {{ color: #1769aa; }}
  </style>
</head>
<body>
  <h1>GLADM Test Results</h1>
  <div class="summary">
    <div class="card"><strong>{total}</strong><br>Total tests</div>
    <div class="card"><strong class="pass">{passed}</strong><br>Passed</div>
    <div class="card"><strong class="fail">{failed}</strong><br>Failed</div>
    <div class="card"><strong class="skip">{skipped}</strong><br>Skipped/not run</div>
  </div>
  <p><a href="combined/report.html">Open combined report</a> | <a href="combined/log.html">Open combined log</a></p>

  <h2>Results by Suite</h2>
  <table>
    <thead><tr><th>Suite</th><th>Tests</th><th>Passed</th><th>Failed</th><th>Details</th></tr></thead>
    <tbody>{suite_cards}</tbody>
  </table>

  <h2>Results by Test</h2>
  <table>
    <thead><tr><th>Status</th><th>Suite</th><th>Test</th><th>Elapsed</th></tr></thead>
    <tbody>{test_rows}</tbody>
  </table>
</body>
</html>
'''

    output_file.write_text(document, encoding="utf-8")
    print(output_file)


if __name__ == "__main__":
    main()
