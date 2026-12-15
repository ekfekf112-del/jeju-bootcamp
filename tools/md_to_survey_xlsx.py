"""설문지 마크다운(.md)을 엑셀 설문 양식(.xlsx)으로 바꾸는 스크립트.

    python tools/md_to_survey_xlsx.py docs/설문지.md            → docs/설문지.xlsx
    python tools/md_to_survey_xlsx.py 입력.md 나올파일.xlsx

만들어지는 엑셀은 확장 프로그램의 엑셀 양식(survey-template.xlsx)과 모양이 같아서
팝업의 "다른 설문 파일 고르기"로 바로 올릴 수 있어요.
마크다운 읽는 규칙은 chrome-extension/parser.js 와 같아요.
"""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_survey_template import build_workbook  # noqa: E402

HINT_HELP = {
    "하나만": "하나만 골라 주세요.",
    "모두 고르기": "모두 골라 주세요.",
    "선택": "선택 문항이에요. 비워 두어도 괜찮아요.",
}
KIND_NAME = {"radio": "객관식", "checkbox": "체크박스", "paragraph": "장문형"}


def parse_md(text: str) -> tuple[dict, list]:
    title, desc, closing = "", [], []
    rows, cur = [], None
    in_head = True

    def flush():
        nonlocal cur
        if not cur:
            return
        kind = "paragraph" if not cur["options"] else ("checkbox" if cur["multi"] else "radio")
        rows.append(("질문", cur["title"], KIND_NAME[kind], "O" if cur["required"] else "X",
                     cur["max"] or None, cur["help"], "O" if cur["other"] else "X", cur["options"]))
        cur = None

    for raw in text.replace("\r", "").split("\n"):
        line = raw.strip()
        if in_head:
            if re.match(r"^#\s+", line):
                title = re.sub(r"^#\s+", "", line)
                continue
            if line == "---" or re.match(r"^#{2,3}\s+", line):
                in_head = False
                if line == "---":
                    continue
            else:
                desc.append(re.sub(r"^[-*]\s+", "· ", line))
                continue

        if re.match(r"^##\s+", line):
            flush(); closing = []
            rows.append(("섹션", re.sub(r"^##\s+", "", line)))
            continue
        if re.match(r"^###\s+", line):
            flush(); closing = []
            q = re.sub(r"^###\s+", "", line)
            m = re.search(r"\s*\(([^()]*)\)\s*$", q)
            hint = ""
            if m:
                hint, q = m.group(1).strip(), q[: m.start()].strip()
            mx = re.search(r"최대\s*(\d+)\s*개", hint + " " + q)
            cur = {
                "title": q, "options": [], "other": False,
                "required": not (hint == "선택" or hint.startswith("선택 ")),
                "multi": bool(re.search(r"모두|여러|최대\s*\d+\s*개", hint + " " + q)),
                "max": int(mx.group(1)) if mx else 0,
                "help": HINT_HELP.get(hint) or (f"최대 {mx.group(1)}개까지 고를 수 있어요." if mx else hint),
            }
            continue
        if line == "---":
            flush(); closing = []
            continue
        opt = re.match(r"^[-*]\s*\[[ xX]?\]\s*(.+)$", line)
        if opt and cur:
            label = opt.group(1).strip()
            if re.match(r"^기타\s*[:：]?\s*_*\s*$", label):
                cur["other"] = True
            else:
                label = re.split(r"\s*(?:→|->)\s*", label)[0]
                label = re.sub(r"_{2,}\s*$", "", label).strip()
                if label:
                    cur["options"].append(label)
            continue
        if line.startswith(">") and cur:
            continue
        if not line:
            continue
        if cur:
            cur["help"] = (cur["help"] + " " + line).strip()
            continue
        closing.append(line)
    flush()

    while desc and not desc[0]:
        desc.pop(0)
    while desc and not desc[-1]:
        desc.pop()
    info = {"설문 제목": title, "설문 설명": "\n".join(desc), "마무리 인사": "\n".join(closing)}
    return info, rows


def main() -> None:
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    src = Path(sys.argv[1]).resolve()
    out = Path(sys.argv[2]).resolve() if len(sys.argv) > 2 else src.with_suffix(".xlsx")
    info, rows = parse_md(src.read_text(encoding="utf-8"))
    questions = sum(1 for r in rows if r[0] == "질문")
    build_workbook(info, rows, out)
    print(f"질문 {questions}개, 섹션 {len(rows) - questions}개")


if __name__ == "__main__":
    main()
