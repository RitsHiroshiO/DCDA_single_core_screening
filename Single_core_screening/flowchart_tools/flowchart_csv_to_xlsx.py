# SPDX-License-Identifier: MIT
"""Flowchart of S2_Util_csv_to_xlsx (ja/en x ppt/word), in the style of the Claude2 / Part 3 flowcharts.
Usage: python flowchart_csv_to_xlsx.py OUTDIR   (needs matplotlib and a Japanese font: Noto Sans JP or IPAGothic)"""
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Polygon
from matplotlib import font_manager as fm

for _f in ["/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc", "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc", "/root/.fonts/NotoSansJP-Regular.ttf", "/root/.fonts/NotoSansJP-Bold.ttf",
           "/usr/share/fonts/opentype/ipafont-gothic/ipagp.ttf"]:
    try:
        fm.fontManager.addfont(_f)
    except Exception:
        pass
from matplotlib import patheffects as pe
_names = {f.name for f in fm.fontManager.ttflist}
_FAKE_BOLD = ("Noto Sans JP" not in _names and "Noto Sans CJK JP" not in _names)          # IPAGothic has no bold face: thicken the strokes instead
plt.rcParams["font.family"] = ("Noto Sans JP" if "Noto Sans JP" in _names else "Noto Sans CJK JP") if not _FAKE_BOLD else "IPAPGothic"

PANEL_FC, PANEL_EC = "#FFFBE8", "#C9A227"
BOX_FC, BOX_EC = "#EEF2FA", "#4A6FA5"
HEX_FC, HEX_EC = "#E8F3E8", "#3C7D3C"
PLAN_FC, PLAN_EC = "#FFF4D6", "#D4A017"
LINE = "#333333"

T = {
 "ja": dict(
  p1="1. 準備と検証", p2="2. 試料ごとの集約", p3="3. 終了",
  start="開始", end="終了",
  setup=("フォルダーと文字コード", "入力：source_csv\n出力：output_xlsx\nUTF-8 以外：Shift_JIS（cp932）"),
  dir="source_csv\nがある？", dirno="無い → エラー表示・終了",
  name="CSV があり、名前が\n「試料名-測線番号.csv」？", nameno="違う → ファイル名を表示・終了",
  list=("試料の一覧", "試料名と測線数を表示"),
  go="開始する？", gono="終了 → 何もせず終了",
  log=("ログを作る", "YYYYMMDDhhmmss_csv_to_xlsx.txt\n開始日時と試料の一覧"),
  read=("測線 CSV を読む・整理する", "UTF-8 かを判定して読み、空行を除く\n同じ測線番号：中身が同じなら1つだけ、\n違えば最後の番号の次として右端の列へ\n最大行数 max_rows を求める"),
  colA=("列 A（angle）", "1行目は見出し（無ければ angle）\n5行目から（行 − 5）× 2 の角度"),
  colB=("列 B 以降（影の幅）", "各測線 CSV の列 B を測線番号の順に\n5行目以降は数値に変換"),
  save=("XLSX を保存", "output_xlsx/<試料名>.xlsx\n同じ名前の XLSX は置き換える"),
  addlog=("ログに追記", "保存日時・測線数・最大行数"),
  more="次の試料へ\n進む？", yes="進む", no="終了 / 最後の試料",
  close=("ログを閉じる", "終了日時を記録\n保存先とログの名前を表示"),
  plan=("追加を勧める処理（提案）",
        "同じ測線番号の重複（-3 と -03）\nと欠番を検出する\nMATLAB 版：既存の XLSX を\n置き換えて保存する\nMATLAB 版：UTF-8 の CSV を\n判定して読む"),
  legend="実線の枠 = 実装済み\n点線の枠 = 提案（未実装）"),
 "en": dict(
  p1="1. Preparation and checks", p2="2. Per-sample aggregation", p3="3. Finish",
  start="Start", end="End",
  setup=("Folders and encoding", "input: source_csv\noutput: output_xlsx\nnon-UTF-8: Shift_JIS (cp932)"),
  dir="source_csv\nexists?", dirno="No → error dialog, stop",
  name="CSV files named\n\"sample-line.csv\"?", nameno="No → show the file name, stop",
  list=("List of samples", "sample names and number of lines"),
  go="Start?", gono="No → stop",
  log=("Create log file", "YYYYMMDDhhmmss_csv_to_xlsx.txt\nstart time and list of samples"),
  read=("Read and sort line CSV files", "detect UTF-8; drop blank rows\nsame line number: same content → use one;\ndifferent → add as the next number (last column)\nfind the largest row count max_rows"),
  colA=("Column A (angle)", "row 1: header (or \"angle\")\nfrom row 5: (row − 5) × 2 deg"),
  colB=("Columns B, C, … (shadow width)", "column B of each line CSV, in line order\nrows 5 and below converted to numbers"),
  save=("Save XLSX", "output_xlsx/<sample>.xlsx\nan existing file is replaced"),
  addlog=("Append to log", "time, number of lines, max_rows"),
  more="Go to the\nnext sample?", yes="Yes", no="No / last sample",
  close=("Close log", "write end time\nshow output folder and log name"),
  plan=("Proposed additions",
        "detect repeated line numbers\n(-3 and -03) and gaps\nMATLAB: replace an existing\nXLSX when saving\nMATLAB: detect and read\nUTF-8 CSV files"),
  legend="Solid box = implemented\nDotted box = proposed\n(not yet implemented)"),
}

class FC:
    def __init__(self, W, H, fs_title, fs_body, fs_panel, fs_small):
        self.fig = plt.figure(figsize=(W, H), dpi=300)
        self.ax = self.fig.add_axes([0, 0, 1, 1])
        self.ax.set_xlim(0, W); self.ax.set_ylim(H, 0); self.ax.axis("off")
        self.ft, self.fb, self.fp, self.fsm = fs_title, fs_body, fs_panel, fs_small
        self.lw = 2.2 if W > 10 else 1.6
        if _FAKE_BOLD:
            _text = self.ax.text
            def text(*a, **k):
                if k.get("fontweight") == "bold":
                    k.pop("fontweight")
                    k["path_effects"] = [pe.withStroke(linewidth=k.get("fontsize", 10) * 0.045, foreground="black")]
                return _text(*a, **k)
            self.ax.text = text

    def panel(self, x, y, w, h, title):
        self.ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0,rounding_size=0.12",
                          fc=PANEL_FC, ec=PANEL_EC, lw=self.lw, zorder=0))
        self.ax.text(x + 0.15, y + 0.12, title, fontsize=self.fp, fontweight="bold", va="top", zorder=1)

    def box(self, cx, cy, w, h, title, body="", plan=False, term=False):
        fc, ec = (PLAN_FC, PLAN_EC) if plan else (BOX_FC, BOX_EC)
        rs = h / 2 if term else 0.08
        self.ax.add_patch(FancyBboxPatch((cx - w/2, cy - h/2), w, h, boxstyle=f"round,pad=0,rounding_size={rs}",
                          fc=fc, ec=ec, lw=self.lw, ls="--" if plan else "-", zorder=2))
        if body:
            self.ax.text(cx, cy, title + "\n", fontsize=self.ft, fontweight="bold", ha="center",
                         va="bottom", zorder=3, linespacing=1.0)
            nl = body.count("\n") + 1
            self.ax.text(cx, cy - 0.02, body, fontsize=self.fb, ha="center", va="top", zorder=3,
                         linespacing=1.25)
            # shift both so the block is centred
        else:
            self.ax.text(cx, cy, title, fontsize=self.ft, fontweight="bold", ha="center", va="center", zorder=3)

    def box2(self, cx, cy, w, h, title, body="", plan=False, term=False):
        """box with title+body vertically centred using measured text extents"""
        fc, ec = (PLAN_FC, PLAN_EC) if plan else (BOX_FC, BOX_EC)
        rs = min(h / 2, 0.3) if term else 0.08
        self.ax.add_patch(FancyBboxPatch((cx - w/2, cy - h/2), w, h, boxstyle=f"round,pad=0,rounding_size={rs}",
                          fc=fc, ec=ec, lw=self.lw, ls="--" if plan else "-", zorder=2))
        pt = 1 / 72
        th = self.ft * 1.25 * pt
        lines = body.split("\n") if body else []
        plain = [l for l in lines if "sqrt" not in l]
        maths = [l for l in lines if "sqrt" in l]
        ph = len(plain) * self.fb * 1.3 * pt
        mh = len(maths) * self.fb * 2.0 * pt
        top = cy - (th + ph + mh) / 2
        self.ax.text(cx, top + th / 2, title, fontsize=self.ft, fontweight="bold", ha="center", va="center", zorder=3)
        if plain:
            self.ax.text(cx, top + th + ph / 2, "\n".join(plain), fontsize=self.fb, ha="center", va="center",
                         zorder=3, linespacing=1.3)
        for i, l in enumerate(maths):
            self.ax.text(cx, top + th + ph + (i + 0.6) * self.fb * 2.0 * pt, l, fontsize=self.fb,
                         ha="center", va="center", zorder=3)

    def hexa(self, cx, cy, w, h, text):
        d = h / 2.2
        pts = [(cx - w/2, cy), (cx - w/2 + d, cy - h/2), (cx + w/2 - d, cy - h/2), (cx + w/2, cy),
               (cx + w/2 - d, cy + h/2), (cx - w/2 + d, cy + h/2)]
        self.ax.add_patch(Polygon(pts, closed=True, fc=HEX_FC, ec=HEX_EC, lw=self.lw * 1.1, zorder=2))
        self.ax.text(cx, cy, text, fontsize=self.fb, fontweight="bold", ha="center", va="center", zorder=3,
                     linespacing=1.2)

    def arrow(self, pts, label=None, lpos=None, ha="left", head=True):
        xs, ys = zip(*pts)
        self.ax.plot(xs[:-1] + (xs[-1],), ys, color=LINE, lw=self.lw, zorder=1, solid_capstyle="butt")
        if head:
            self.ax.annotate("", xy=pts[-1], xytext=pts[-2],
                             arrowprops=dict(arrowstyle="-|>", color=LINE, lw=self.lw,
                                             mutation_scale=22 if self.lw > 2 else 15, shrinkA=0, shrinkB=0),
                             zorder=4)
        if label:
            self.ax.text(*lpos, label, fontsize=self.fsm, ha=ha, va="center", zorder=5,
                         bbox=dict(fc="white", ec="none", pad=1.5), linespacing=1.15)

    def note(self, x, y, text, ha="center", va="top", rot=0):
        self.ax.text(x, y, text, fontsize=self.fsm, ha=ha, va=va, zorder=3, linespacing=1.2, rotation=rot)

    def save(self, path):
        self.fig.savefig(path, dpi=300)
        plt.close(self.fig)






def ppt(lang, path):
    t = T[lang]
    f = FC(13.33, 7.5, 18, 14, 18, 13)
    f.panel(0.08, 0.08, 4.52, 7.32, t["p1"])
    f.panel(4.82, 0.08, 4.68, 7.32, t["p2"])
    f.panel(9.7, 0.08, 3.55, 7.32, t["p3"])
    # panel 1
    cx = 2.34
    f.box2(cx, 0.78, 1.5, 0.42, t["start"], term=True)
    f.box2(cx, 1.62, 3.6, 1.0, *t["setup"])
    f.hexa(cx, 2.6, 2.6, 0.62, t["dir"])
    f.note(cx, 2.95, t["dirno"])
    f.hexa(cx, 3.75, 4.2, 0.74, t["name"])
    f.note(cx, 4.15, t["nameno"])
    f.box2(cx, 4.9, 3.6, 0.6, *t["list"])
    f.hexa(cx, 5.6, 2.0, 0.46, t["go"])
    f.note(cx, 5.86, t["gono"])
    f.box2(cx, 6.8, 4.2, 0.8, *t["log"])
    f.arrow([(cx, 0.99), (cx, 1.12)])
    f.arrow([(cx, 2.12), (cx, 2.29)])
    f.arrow([(cx, 3.28), (cx, 3.38)])
    f.arrow([(cx, 4.48), (cx, 4.6)])
    f.arrow([(cx, 5.2), (cx, 5.37)])
    f.arrow([(cx, 6.2), (cx, 6.4)])
    f.arrow([(cx + 2.1, 6.8), (4.71, 6.8), (4.71, 1.0), (5.1, 1.0)])
    # panel 2
    c2 = 7.15
    f.box2(c2, 1.3, 4.5, 1.55, *t["read"])
    f.box2(c2, 2.75, 3.9, 0.8, *t["colA"])
    f.box2(c2, 3.8, 4.3, 0.8, *t["colB"])
    f.box2(c2, 4.82, 3.9, 0.8, *t["save"])
    f.box2(c2, 5.7, 3.4, 0.6, *t["addlog"])
    f.hexa(c2, 6.65, 2.5, 0.7, t["more"])
    f.arrow([(c2, 2.075), (c2, 2.35)])
    f.arrow([(c2, 3.15), (c2, 3.4)])
    f.arrow([(c2, 4.2), (c2, 4.425)])
    f.arrow([(c2, 5.175), (c2, 5.4)])
    f.arrow([(c2, 6.0), (c2, 6.3)])
    f.arrow([(c2 - 1.25, 6.65), (5.0, 6.65), (5.0, 1.0)], head=False)
    f.ax.text(5.08, 6.47, t["yes"], fontsize=f.fsm, ha="left", va="center")
    f.arrow([(c2 + 1.25, 6.65), (9.6, 6.65), (9.6, 1.0), (9.875, 1.0)])
    f.ax.text(9.05, 6.3, t["no"].replace(" / ", " /\n"), fontsize=f.fsm, ha="center", va="center", linespacing=1.15)
    # panel 3
    c3 = 11.475
    f.box2(c3, 1.0, 3.2, 0.95, *t["close"])
    f.box2(c3, 1.95, 1.5, 0.45, t["end"], term=True)
    f.arrow([(c3, 1.475), (c3, 1.725)])
    f.save(path)


def word(lang, path):
    t = T[lang]
    f = FC(6.3, 9.0, 11, 9, 11, 8.5)
    f.panel(0.05, 0.05, 3.05, 8.9, t["p1"])
    f.panel(3.2, 0.05, 3.05, 6.55, t["p2"])
    f.panel(3.2, 6.7, 3.05, 2.25, t["p3"])
    # panel 1
    cx = 1.575
    f.box2(cx, 0.55, 0.9, 0.3, t["start"], term=True)
    f.box2(cx, 1.25, 2.7, 0.8, *t["setup"])
    f.hexa(cx, 2.1, 1.6, 0.48, t["dir"])
    f.note(cx, 2.37, t["dirno"])
    f.hexa(cx, 3.15, 2.8, 0.6, t["name"])
    f.note(cx, 3.48, t["nameno"])
    f.box2(cx, 4.2, 2.6, 0.5, *t["list"])
    f.hexa(cx, 4.95, 1.3, 0.38, t["go"])
    f.note(cx, 5.17, t["gono"])
    f.box2(cx, 6.0, 2.85, 0.5, *t["log"])
    f.arrow([(cx, 0.7), (cx, 0.85)])
    f.arrow([(cx, 1.65), (cx, 1.86)])
    f.arrow([(cx, 2.6), (cx, 2.85)])
    f.arrow([(cx, 3.72), (cx, 3.95)])
    f.arrow([(cx, 4.45), (cx, 4.76)])
    f.arrow([(cx, 5.4), (cx, 5.75)])
    f.arrow([(cx, 6.25), (cx, 6.5), (3.15, 6.5), (3.15, 0.75), (3.425, 0.75)])
    # panel 2
    c2 = 4.8
    f.box2(c2, 0.97, 2.75, 1.15, t["read"][0], t["read"][1].replace("、\n違えば", "\n違えば").replace(" → use one;\ndifferent → add as the next number (last column)", " →\nuse one; different → add as\nthe next number (last column)"))
    f.box2(c2, 2.05, 2.65, 0.6, *t["colA"])
    f.box2(c2, 2.9, 2.65, 0.6, t["colB"][0], t["colB"][1].replace(" line CSV, in line order", " CSV, by line").replace("rows 5 and below converted to numbers", "rows 5 and below → numbers"))
    f.box2(c2, 3.72, 2.5, 0.58, *t["save"])
    f.box2(c2, 4.45, 2.5, 0.45, *t["addlog"])
    f.hexa(c2, 5.25, 1.75, 0.55, t["more"])
    for a_, b_ in [(1.5, 1.75), (2.35, 2.6), (3.2, 3.43), (4.01, 4.225), (4.675, 4.975)]:
        f.arrow([(c2, a_), (c2, b_)])
    f.arrow([(c2 - 0.875, 5.25), (3.3, 5.25), (3.3, 0.75)], head=False)
    f.ax.text(3.36, 5.1, t["yes"], fontsize=f.fsm, ha="left", va="center")
    f.arrow([(c2, 5.525), (c2, 7.45 - 0.33)])
    f.ax.text(c2 + 0.08, 5.75, t["no"], fontsize=f.fsm, ha="left", va="center")
    # panel 3
    f.box2(c2, 7.45, 2.6, 0.66, *t["close"])
    f.box2(c2, 8.3, 0.9, 0.3, t["end"], term=True)
    f.arrow([(c2, 7.78), (c2, 8.15)])
    # proposal and legend in panel 1 bottom
    f.save(path)


if __name__ == "__main__":
    out = sys.argv[1]
    for lang in ("ja", "en"):
        ppt(lang, f"{out}/S2_Flowchart_csv_to_xlsx_ppt_{lang}.png")
        word(lang, f"{out}/S2_Flowchart_csv_to_xlsx_word_{lang}.png")
