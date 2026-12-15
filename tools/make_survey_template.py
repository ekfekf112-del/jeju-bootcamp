"""설문 엑셀 양식(survey-template.xlsx)을 만드는 스크립트.

엑셀 양식은 이 스크립트로 만들어서 Git으로 버전을 관리합니다.
양식을 바꿀 때는 엑셀 파일을 직접 고치지 말고 이 파일을 고친 뒤 다시 실행하세요.

    python tools/make_survey_template.py

- 양식 버전을 올릴 때는 TEMPLATE_VERSION 과 chrome-extension/CHANGELOG.md 를 함께 고칩니다.
- 결과 파일: chrome-extension/survey-template.xlsx
  (확장 프로그램 팝업의 "엑셀 양식 내려받기"가 이 파일을 내려줍니다.)
"""
from pathlib import Path

from openpyxl import Workbook
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.worksheet.datavalidation import DataValidation

TEMPLATE_VERSION = "1.1"
OPTION_COLUMNS = 15  # 보기1 ~ 보기15

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "chrome-extension" / "survey-template.xlsx"

SEA = "0B5D6B"
SEA_LIGHT = "D8EEF0"
TANGERINE = "FF8A1F"
TANGERINE_LIGHT = "FFF1E0"

INFO = {
    "설문 제목": "제주 여행 경험 조사 설문",
    "설문 설명": (
        "안녕하세요! 제주 여행자를 위한 앱을 기획하면서 여행 경험을 듣고 있습니다.\n"
        "좋았던 점이든 불편했던 점이든 있는 그대로 답해 주세요. 정답은 없습니다.\n\n"
        "· 문항 수: 10문항 (약 3분)\n· 응답은 익명으로 모이며, 앱 기획에만 쓰입니다."
    ),
    "마무리 인사": "설문에 참여해 주셔서 감사합니다! 🍊",
}

# (구분, 제목, 종류, 필수, 최대 선택, 설명, 기타, [보기...])
ROWS = [
    ("섹션", "기본 정보"),
    ("질문", "1. 나이대를 골라 주세요.", "객관식", "O", None, "", "X",
     ["10대", "20대", "30대", "40대", "50대", "60대 이상"]),
    ("질문", "2. 이번(또는 가장 최근) 제주 여행은 누구와 함께했나요?", "객관식", "O", None, "", "O",
     ["혼자", "친구·연인", "가족 (아이 동반)", "가족 (아이 없음)", "단체·회사"]),
    ("섹션", "여행 경험"),
    ("질문", "3. 제주에서 가장 많이 쓴 이동 수단은 무엇인가요?", "객관식", "O", None, "하나만 골라 주세요.", "O",
     ["렌터카", "버스", "택시", "자전거·전동킥보드", "투어 버스·여행사 차량"]),
    ("질문", "4. 여행 중 불편했던 점이 있었다면 모두 골라 주세요.", "체크박스", "O", None,
     "여러 개 고를 수 있어요. 불편했던 점이 없었다면 마지막 보기를 골라 주세요.", "O",
     ["버스 노선을 알기 어려움", "버스 도착 시간을 알기 어려움", "주차할 곳 찾기",
      "갑작스러운 날씨 변화 (바람, 비, 안개)", "식당·카페 대기 시간", "식당·카페 영업시간을 알기 어려움",
      "관광지 혼잡도를 미리 알기 어려움", "오름·관광지가 출입 통제 중인지 알기 어려움",
      "오름·관광지 휴무일을 알기 어려움", "화장실 위치를 찾기 어려움", "입장료를 미리 알기 어려움", "음식값을 미리 알기 어려움",
      "외국어 안내 부족", "불편했던 점이 없었다"]),
    ("질문", "5. 4번에서 고른 불편 때문에 여행 일정이 바뀐 적이 있나요?", "객관식", "O", None, "", "X",
     ["일정은 그대로였다", "일정을 일부 바꿨다", "계획한 곳을 아예 가지 못했다"]),
    ("질문", "6. 여행 정보는 주로 어디서 찾았나요?", "체크박스", "O", None, "모두 골라 주세요.", "O",
     ["포털 검색 (네이버, 구글 등)", "지도 앱", "인스타그램·유튜브 등 SNS", "여행 블로그·카페",
      "제주 공식 관광 사이트·앱", "현지 사람, 숙소 직원에게 물어봄", "따로 찾아보지 않았다"]),
    ("질문", "7. 정보를 찾을 때 아쉬웠던 점에 가장 가까운 것을 골라 주세요.", "객관식", "O", None, "하나만 골라 주세요.", "O",
     ["정보가 오래되어 실제와 달랐다", "여러 앱·사이트를 오가야 했다", "광고가 너무 많았다",
      "지금 상황을 바로 알 수 없었다 (예: 날씨, 혼잡, 출입 통제)", "아쉬운 점이 없었다", "정보를 따로 찾아보지 않았다"]),
    ("질문", "8. 제주 여행 앱에 다음 기능이 있다면 쓰고 싶은 것을 골라 주세요.", "체크박스", "O", 2,
     "최대 2개까지 고를 수 있어요.", "O",
     ["날씨에 맞춘 코스 추천", "관광지·오름 혼잡도 알림", "관광지·오름 출입 통제 알림", "버스 도착 시간 안내",
      "주차장 빈자리 정보", "근처 식당 대기 정보", "제주 이야기(전설, 역사) 안내", "쓰고 싶은 기능이 없다"]),
    ("질문", "9. 다시 제주를 여행한다면, 8번에서 고른 기능이 있는 앱을 쓸 생각이 있나요?", "객관식", "O", None, "", "X",
     ["쓸 것 같다", "잘 모르겠다", "쓰지 않을 것 같다", '8번에서 "없다"를 골랐다']),
    ("섹션", "자유 의견"),
    ("질문", '10. 제주 여행 중 "이런 게 있었으면" 싶었던 순간이 있었다면 자유롭게 적어 주세요.', "장문형", "X", None,
     "선택 문항이에요. 비워 두어도 괜찮아요.", "X", []),
]

HOW_TO = [
    ("설문 엑셀 양식 사용법", None),
    (f"양식 버전 {TEMPLATE_VERSION}", None),
    ("", None),
    ("1. '설문 정보' 시트", "설문 제목, 설문 설명, 마무리 인사를 B열에 적어요."),
    ("2. '질문' 시트", "한 줄에 질문 하나씩 적어요. 지금 들어 있는 10문항은 예시라서 지우고 새로 써도 돼요."),
    ("   구분", "질문 또는 섹션. 섹션은 구글 폼에서 페이지를 나눠요 (첫 질문 앞의 섹션은 나누지 않아요)."),
    ("   질문 / 섹션 제목", "질문 문장이나 섹션 이름."),
    ("   종류", "객관식(하나 고르기) / 체크박스(여러 개 고르기) / 장문형(긴 글) / 단답형(짧은 글)."),
    ("   필수", "O = 꼭 답해야 함, X = 선택. 비워 두면 O."),
    ("   최대 선택", "체크박스에서 고를 수 있는 최대 개수. 구글 폼에서는 직접 설정해야 해요."),
    ("   설명", "질문 아래 작게 보이는 안내 문구. 비워도 돼요."),
    ("   기타", "O이면 '기타(직접 입력)' 보기를 추가해요."),
    ("   보기1~보기15", "객관식·체크박스의 보기를 왼쪽부터 차례로 적어요. 장문형·단답형은 비워요."),
    ("", None),
    ("3. 저장", "파일 형식은 그대로 '.xlsx'로 저장해요."),
    ("4. 확장 프로그램", "팝업에서 '다른 설문 파일 고르기'로 이 엑셀 파일을 올리면 미리보기가 나와요."),
]


def build_workbook(info_values: dict, rows: list, out: Path) -> None:
    """설문 정보와 질문 줄로 양식과 똑같은 모양의 엑셀을 만든다."""
    wb = Workbook()
    thin = Side(style="thin", color="C9DADB")
    border = Border(left=thin, right=thin, top=thin, bottom=thin)
    head_font = Font(bold=True, color="FFFFFF")
    head_fill = PatternFill("solid", fgColor=SEA)
    wrap = Alignment(wrap_text=True, vertical="top")

    # ---- 사용법 ----
    how = wb.active
    how.title = "사용법"
    for r, (a, b) in enumerate(HOW_TO, start=1):
        how.cell(r, 1, a)
        if b:
            how.cell(r, 2, b).alignment = wrap
    how["A1"].font = Font(bold=True, size=16, color=SEA)
    how["A2"].font = Font(bold=True, color=TANGERINE)
    how.column_dimensions["A"].width = 22
    how.column_dimensions["B"].width = 90

    # ---- 설문 정보 ----
    info = wb.create_sheet("설문 정보")
    info.append(["항목", "내용"])
    for k, v in info_values.items():
        info.append([k, v])
    info.append(["양식 버전", TEMPLATE_VERSION])
    for c in info[1]:
        c.font, c.fill, c.border = head_font, head_fill, border
    for row in info.iter_rows(min_row=2):
        row[0].font = Font(bold=True, color=SEA)
        row[0].fill = PatternFill("solid", fgColor=SEA_LIGHT)
        for c in row:
            c.alignment, c.border = wrap, border
    info["B3"].alignment = wrap
    info.row_dimensions[3].height = 95
    info.column_dimensions["A"].width = 14
    info.column_dimensions["B"].width = 80

    # ---- 질문 ----
    q = wb.create_sheet("질문")
    header = ["구분", "질문 / 섹션 제목", "종류", "필수", "최대 선택", "설명", "기타"] + [f"보기{i}" for i in range(1, OPTION_COLUMNS + 1)]
    q.append(header)
    for row in rows:
        if row[0] == "섹션":
            q.append(list(row))
            continue
        kind, title, typ, req, mx, desc, other, opts = row
        q.append([kind, title, typ, req, mx, desc, other] + opts)

    for c in q[1]:
        c.font, c.fill, c.border = head_font, head_fill, border
        c.alignment = Alignment(horizontal="center", vertical="center")
    last_col = len(header)
    for r in range(2, q.max_row + 1):
        is_section = q.cell(r, 1).value == "섹션"
        for col in range(1, last_col + 1):
            cell = q.cell(r, col)
            cell.border = border
            cell.alignment = wrap
            if is_section:
                cell.fill = PatternFill("solid", fgColor=SEA_LIGHT)
                cell.font = Font(bold=True, color=SEA)
    q.freeze_panes = "C2"
    widths = {"A": 7, "B": 46, "C": 10, "D": 6, "E": 9, "F": 30, "G": 6}
    for col, w in widths.items():
        q.column_dimensions[col].width = w
    for i in range(OPTION_COLUMNS):
        q.column_dimensions[q.cell(1, 8 + i).column_letter].width = 18

    # 드롭다운 (엑셀에서 칸을 누르면 고를 수 있음)
    max_rows = 300
    for col, values, title in [
        ("A", "질문,섹션", "구분"),
        ("C", "객관식,체크박스,장문형,단답형", "종류"),
        ("D", "O,X", "필수"),
        ("G", "O,X", "기타"),
    ]:
        dv = DataValidation(type="list", formula1=f'"{values}"', allow_blank=True,
                            showErrorMessage=True, errorTitle=title, error=f"{values.replace(',', ', ')} 중에서 골라 주세요.")
        q.add_data_validation(dv)
        dv.add(f"{col}2:{col}{max_rows}")
    num = DataValidation(type="whole", operator="between", formula1="1", formula2=str(OPTION_COLUMNS),
                         allow_blank=True, showErrorMessage=True, errorTitle="최대 선택", error=f"1~{OPTION_COLUMNS} 사이 숫자를 적어 주세요.")
    q.add_data_validation(num)
    num.add(f"E2:E{max_rows}")

    wb.active = wb.sheetnames.index("질문")
    wb.properties.title = "설문 엑셀 양식"
    wb.properties.version = TEMPLATE_VERSION
    wb.properties.creator = "jeju-bootcamp"
    out.parent.mkdir(parents=True, exist_ok=True)
    wb.save(out)
    print(f"saved {out.relative_to(ROOT)} (template version {TEMPLATE_VERSION}, {len(rows)} rows)")


def main() -> None:
    build_workbook(INFO, ROWS, OUT)


if __name__ == "__main__":
    main()
