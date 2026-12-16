"""Validate that render_report_docx.py output contains expected metadata."""
import zipfile
import xml.etree.ElementTree as ET
import sys


def main():
    path = sys.argv[1]
    with zipfile.ZipFile(path) as z:
        doc = ET.fromstring(z.read("word/document.xml"))
        ns = {"w": "http://schemas.openxmlformats.org/wordprocessingml/2006/main"}
        text = "".join(t.text or "" for t in doc.findall(".//w:t", ns))

        checks = [
            "TestStudent", "2024001", "2024",
            "ComputerScience", "ProfTest", "LinuxKernelLab", "2026-05-25"
        ]
        all_ok = True
        for check in checks:
            if check in text:
                print("FOUND: " + check)
            else:
                print("MISSING: " + check)
                all_ok = False
        if not all_ok:
            sys.exit(1)


if __name__ == "__main__":
    main()
