import argparse
import copy
import zipfile
from pathlib import Path
import xml.etree.ElementTree as ET


NS = {
    "w": "http://schemas.openxmlformats.org/wordprocessingml/2006/main",
    "r": "http://schemas.openxmlformats.org/officeDocument/2006/relationships",
    "pkg": "http://schemas.openxmlformats.org/package/2006/relationships",
    "ct": "http://schemas.openxmlformats.org/package/2006/content-types",
}
W = "{%s}" % NS["w"]
R = "{%s}" % NS["r"]
PKG = "{%s}" % NS["pkg"]
CT = "{%s}" % NS["ct"]

FONT_HEITI = "\u9ed1\u4f53"
FONT_SONGTI = "\u5b8b\u4f53"

LABEL_COURSE = "\u8bfe\u7a0b\u540d\u79f0"
LABEL_DATE = "\u62a5\u544a\u65f6\u95f4"
LABEL_NAME = "\u5b66\u751f\u59d3\u540d"
LABEL_NUMBER = "\u5b66    \u53f7"
LABEL_MAJOR = "\u4e13    \u4e1a"
LABEL_INSTRUCTOR = "\u4efb\u8bfe\u6559\u5e08"
TITLE_SUFFIX = "\u7ea7\u672c\u79d1\u751f\u8bfe\u7a0b\u62a5\u544a"

SECTION_EXPERIMENT = "\u5b9e\u9a8c"
LEVEL1_PREFIX = "\u4e00\u3001"
FIGURE_PREFIX = "\u56fe"
TOC_EXPERIMENT_1 = "\u4e00 XXXX\u5b9e\u9a8c\uff08\u6216\u8005\u8bbe\u8ba1\uff09"
TOC_EXPERIMENT_2 = "\u4e8c XXXX\u5b9e\u9a8c\uff08\u6216\u8005\u8bbe\u8ba1\uff09"
SECTION_HEADINGS = {
    "1.\u5b9e\u9a8c\u76ee\u7684  ",
    "2.\u5b9e\u9a8c\u5185\u5bb9",
    "3.\u5b9e\u9a8c\u6b65\u9aa4    ",
    "4.\u8fd0\u884c\u7ed3\u679c",
    "5.\u6d41\u7a0b\u56fe",
    "6.\u5b9e\u9a8c\u4f53\u4f1a",
}


def paragraph_text(p):
    return "".join(t.text or "" for t in p.findall(".//w:t", NS))


def ensure(parent, tag):
    child = parent.find(f"w:{tag}", NS)
    if child is None:
        child = ET.SubElement(parent, W + tag)
    return child


def apply_run_style(run, east_asia_font, latin_font, size_half_points, bold=False):
    rpr = ensure(run, "rPr")
    rfonts = ensure(rpr, "rFonts")
    rfonts.set(W + "ascii", latin_font)
    rfonts.set(W + "eastAsia", east_asia_font)
    rfonts.set(W + "hAnsi", latin_font)
    ensure(rpr, "sz").set(W + "val", str(size_half_points))
    ensure(rpr, "szCs").set(W + "val", str(size_half_points))
    b = rpr.find("w:b", NS)
    if bold and b is None:
        ET.SubElement(rpr, W + "b")
    if not bold and b is not None:
        rpr.remove(b)


def apply_paragraph_style(p, kind):
    ppr = ensure(p, "pPr")
    spacing = ensure(ppr, "spacing")
    spacing.set(W + "line", "360")
    spacing.set(W + "lineRule", "auto")

    ind = ppr.find("w:ind", NS)
    if kind == "body":
        if ind is None:
            ind = ET.SubElement(ppr, W + "ind")
        ind.set(W + "firstLineChars", "200")
    elif ind is not None:
        ppr.remove(ind)

    jc = ppr.find("w:jc", NS)
    if kind in {"image", "caption"}:
        if jc is None:
            jc = ET.SubElement(ppr, W + "jc")
        jc.set(W + "val", "center")
    elif jc is not None:
        ppr.remove(jc)

    for run in p.findall("w:r", NS):
        if kind == "title":
            apply_run_style(run, FONT_HEITI, "Times New Roman", 30, bold=True)
        elif kind == "subtitle":
            apply_run_style(run, FONT_HEITI, "Times New Roman", 24, bold=True)
        else:
            apply_run_style(run, FONT_SONGTI, "Times New Roman", 24, bold=False)


def replace_placeholder_runs(p, value):
    runs = p.findall("w:r", NS)
    if not runs:
        return
    placeholder_run = runs[-1]
    space_run = copy.deepcopy(placeholder_run)
    rpr = space_run.find("w:rPr", NS)
    if rpr is not None:
        underline = rpr.find("w:u", NS)
        if underline is not None:
            rpr.remove(underline)
    for t in space_run.findall("w:t", NS):
        t.text = " "
    p.insert(list(p).index(placeholder_run), space_run)
    texts = placeholder_run.findall("w:t", NS)
    if texts:
        texts[0].text = value
        for extra in texts[1:]:
            extra.text = ""


def replace_grade_run(p, grade):
    runs = p.findall("w:r", NS)
    if not runs:
        return
    first_text = "".join(t.text or "" for t in runs[0].findall(".//w:t", NS))
    if first_text.strip() == "":
        texts = runs[0].findall("w:t", NS)
        if texts:
            texts[0].text = grade
            for extra in texts[1:]:
                extra.text = ""


def next_rid(rels_root):
    used = [
        int(rel.attrib["Id"][3:])
        for rel in rels_root.findall(f"{PKG}Relationship")
        if rel.attrib.get("Id", "").startswith("rId")
        and rel.attrib["Id"][3:].isdigit()
    ]
    return max(used, default=0) + 1


def copy_images_and_rewrite_rids(template_files, content_files, content_doc):
    template_rels = ET.fromstring(template_files["word/_rels/document.xml.rels"])
    content_rels = ET.fromstring(content_files["word/_rels/document.xml.rels"])
    rel_map = {}
    next_id = next_rid(template_rels)

    for rel in content_rels.findall(f"{PKG}Relationship"):
        if not rel.attrib.get("Type", "").endswith("/image"):
            continue
        old_id = rel.attrib["Id"]
        new_id = f"rId{next_id}"
        next_id += 1
        target = rel.attrib["Target"]
        rel_map[old_id] = new_id
        ET.SubElement(
            template_rels,
            PKG + "Relationship",
            {"Id": new_id, "Type": rel.attrib["Type"], "Target": target},
        )
        template_files[f"word/{target}"] = content_files[f"word/{target}"]

    for blip in content_doc.findall(
        ".//a:blip", {"a": "http://schemas.openxmlformats.org/drawingml/2006/main"}
    ):
        old_id = blip.attrib.get(R + "embed")
        if old_id in rel_map:
            blip.set(R + "embed", rel_map[old_id])

    template_files["word/_rels/document.xml.rels"] = ET.tostring(
        template_rels, encoding="utf-8", xml_declaration=True
    )

    content_types = ET.fromstring(template_files["[Content_Types].xml"])
    if not any(
        node.tag == CT + "Default" and node.attrib.get("Extension") == "png"
        for node in content_types
    ):
        ET.SubElement(
            content_types,
            CT + "Default",
            {"Extension": "png", "ContentType": "image/png"},
        )
    template_files["[Content_Types].xml"] = ET.tostring(
        content_types, encoding="utf-8", xml_declaration=True
    )


def normalize_body(body, start_index):
    for p in body.findall("w:p", NS)[start_index:]:
        text = paragraph_text(p).strip()
        has_drawing = p.find(".//w:drawing", NS) is not None
        if text.startswith(LEVEL1_PREFIX):
            apply_paragraph_style(p, "title")
        elif text[:1].isdigit() and f".{SECTION_EXPERIMENT}" in text:
            apply_paragraph_style(p, "subtitle")
        elif has_drawing:
            apply_paragraph_style(p, "image")
        elif text.startswith(FIGURE_PREFIX):
            apply_paragraph_style(p, "caption")
        elif text:
            apply_paragraph_style(p, "body")


def render(args):
    with zipfile.ZipFile(args.template) as z:
        template_files = {name: z.read(name) for name in z.namelist()}
    with zipfile.ZipFile(args.content) as z:
        content_files = {name: z.read(name) for name in z.namelist()}

    template_doc = ET.fromstring(template_files["word/document.xml"])
    content_doc = ET.fromstring(content_files["word/document.xml"])
    template_body = template_doc.find("w:body", NS)
    content_body = content_doc.find("w:body", NS)

    replacements = {
        LABEL_COURSE: args.course_name,
        LABEL_DATE: args.report_date,
        LABEL_NAME: args.student_name,
        LABEL_NUMBER: args.student_number,
        LABEL_MAJOR: args.major,
        LABEL_INSTRUCTOR: args.instructor,
    }
    for p in template_body.findall("w:p", NS):
        text = paragraph_text(p)
        if TITLE_SUFFIX in text:
            replace_grade_run(p, args.grade)
        for key, value in replacements.items():
            if key in text:
                replace_placeholder_runs(p, value)

    for p in list(template_body.findall("w:p", NS)):
        if paragraph_text(p) in {TOC_EXPERIMENT_1, TOC_EXPERIMENT_2}:
            template_body.remove(p)
    seen = {}
    for p in list(template_body.findall("w:p", NS)):
        text = paragraph_text(p)
        if text in SECTION_HEADINGS:
            seen[text] = seen.get(text, 0) + 1
            if seen[text] > 1:
                template_body.remove(p)

    sect_pr = template_body.find("w:sectPr", NS)
    if sect_pr is not None:
        template_body.remove(sect_pr)
    page_break = ET.Element(W + "p")
    ET.SubElement(ET.SubElement(page_break, W + "r"), W + "br").set(W + "type", "page")
    template_body.append(page_break)

    copy_images_and_rewrite_rids(template_files, content_files, content_doc)
    for child in list(content_body):
        if child.tag != W + "sectPr":
            template_body.append(copy.deepcopy(child))
    if sect_pr is not None:
        template_body.append(sect_pr)

    normalize_body(template_body, 25)
    template_files["word/document.xml"] = ET.tostring(
        template_doc, encoding="utf-8", xml_declaration=True
    )

    with zipfile.ZipFile(args.output, "w", zipfile.ZIP_DEFLATED) as z:
        for name, data in template_files.items():
            z.writestr(name, data)


def parse_args():
    parser = argparse.ArgumentParser()
    parser.add_argument("--template", type=Path, required=True)
    parser.add_argument("--content", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--student-name", required=True)
    parser.add_argument("--student-number", required=True)
    parser.add_argument("--grade", required=True)
    parser.add_argument("--major", required=True)
    parser.add_argument("--instructor", required=True)
    parser.add_argument("--course-name", required=True)
    parser.add_argument("--report-date", required=True)
    return parser.parse_args()


if __name__ == "__main__":
    render(parse_args())
