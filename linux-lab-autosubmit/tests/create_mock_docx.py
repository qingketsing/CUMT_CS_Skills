"""Create minimal valid DOCX files for testing render_report_docx.py."""
import zipfile
import io
import sys


def make_minimal_docx(path, body_xml):
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("[Content_Types].xml", """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
</Types>""")
        z.writestr("_rels/.rels", """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>""")
        z.writestr("word/_rels/document.xml.rels", """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"/>""")
        z.writestr("word/document.xml", body_xml)
    with open(path, "wb") as f:
        f.write(buf.getvalue())


TEMPLATE_BODY = u"""<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    <w:p><w:r><w:t>课程名称</w:t></w:r></w:p>
    <w:p><w:r><w:t>报告时间</w:t></w:r></w:p>
    <w:p><w:r><w:t>学生姓名</w:t></w:r></w:p>
    <w:p><w:r><w:t>学    号</w:t></w:r></w:p>
    <w:p><w:r><w:t>专    业</w:t></w:r></w:p>
    <w:p><w:r><w:t>任课教师</w:t></w:r></w:p>
    <w:p><w:r><w:t>级本科生课程报告</w:t></w:r></w:p>
    <w:p><w:r><w:t>一 XXXX实验（或者设计）</w:t></w:r></w:p>
    <w:p><w:r><w:t>二 XXXX实验（或者设计）</w:t></w:r></w:p>
    <w:p><w:r><w:t>1.实验目的  </w:t></w:r></w:p>
    <w:p><w:r><w:t>2.实验内容</w:t></w:r></w:p>
    <w:p><w:r><w:t>3.实验步骤    </w:t></w:r></w:p>
    <w:p><w:r><w:t>4.运行结果</w:t></w:r></w:p>
    <w:p><w:r><w:t>5.流程图</w:t></w:r></w:p>
    <w:p><w:r><w:t>6.实验体会</w:t></w:r></w:p>
    <w:sectPr><w:pgSz w:w="11906" w:h="16838"/></w:sectPr>
  </w:body>
</w:document>"""

CONTENT_BODY = u"""<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    <w:p><w:r><w:t>一、Linux实验一</w:t></w:r></w:p>
    <w:p><w:r><w:t>1.实验目的  </w:t></w:r></w:p>
    <w:p><w:r><w:t>了解Linux系统调用机制</w:t></w:r></w:p>
    <w:p><w:r><w:t>2.实验内容</w:t></w:r></w:p>
    <w:p><w:r><w:t>添加一个自定义系统调用</w:t></w:r></w:p>
  </w:body>
</w:document>"""


if __name__ == "__main__":
    template_path = sys.argv[1]
    content_path = sys.argv[2]
    make_minimal_docx(template_path, TEMPLATE_BODY)
    make_minimal_docx(content_path, CONTENT_BODY)
    print("Mock DOCX files created successfully")
