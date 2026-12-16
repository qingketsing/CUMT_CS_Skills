# Report Workflow

Use this reference only when the user requests report tasks.

## Required Metadata

- student name
- student number
- grade, such as `2024`
- major
- instructor
- course name

## Template Rules

- Preserve the supplied `lab-report.docx` cover, margins, title styling, and default template layout.
- Replace only blank cover fields; do not rebuild the cover from scratch.
- Fill the cover title grade placeholder so the title reads like `2024\u7ea7\u672c\u79d1\u751f\u8bfe\u7a0b\u62a5\u544a`.
- Keep one visible space between each cover label and filled value; the space must not be underlined.
- Keep the final submitted file name exactly `lab-report.docx`.
- Do not modify or replace the repository `readme.md`.

## Formatting Rules

- Level-1 headings: Chinese numerals, for example `\u4e00\u3001\u5b9e\u9a8c\u540d\u79f0`; use bold SimHei-like styling.
- Level-2 headings: numbered headings, for example `1.\u5b9e\u9a8c\u76ee\u7684`; use bold small-four styling.
- Body text: Songti-like Chinese font, Times New Roman for Latin text, small-four size, first-line indent of two Chinese characters.
- Line spacing: about 1.5 lines or fixed value close to 20 pt.
- Images: centered, with a centered figure caption below.
- Tables: centered, with a table title above.

## Content Rules

- Use the six sections expected by the template:
  - `\u5b9e\u9a8c\u76ee\u7684`
  - `\u5b9e\u9a8c\u5185\u5bb9`
  - `\u5b9e\u9a8c\u6b65\u9aa4`
  - `\u8fd0\u884c\u7ed3\u679c`
  - `\u6d41\u7a0b\u56fe`
  - `\u5b9e\u9a8c\u4f53\u4f1a`
- Keep report dates before the current date.
- Assign dates in ascending order matching the report order.
- Prefer real screenshots from the actual course environment, especially VSCode/Bochs output when required by the lab.
- Draw real flowcharts as images; do not use plain-text box diagrams.

## Rendering

- If the report body is first generated with Pandoc, pass the provided template as `--reference-doc`.
- Then run `scripts/render_report_docx.py` to merge the generated body into the original cover/template and fill metadata.
- Open or validate the DOCX structure before submission. A valid DOCX must not show Word's "unreadable content" warning.
