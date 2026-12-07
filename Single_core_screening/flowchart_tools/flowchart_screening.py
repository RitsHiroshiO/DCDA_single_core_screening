# SPDX-License-Identifier: MIT
"""Flowchart of S2_Main_screening (v5) (ja/en x ppt/word), in the style of the Claude2 / Part 3 flowcharts.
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
plt.rcParams["font.family"] = [("Noto Sans JP" if "Noto Sans JP" in _names else "Noto Sans CJK JP") if not _FAKE_BOLD else "IPAPGothic", "DejaVu Sans"]   # DejaVu: ≤ ≥ etc.

PANEL_FC, PANEL_EC = "#FFFBE8", "#C9A227"
BOX_FC, BOX_EC = "#EEF2FA", "#4A6FA5"
HEX_FC, HEX_EC = "#E8F3E8", "#3C7D3C"
PLAN_FC, PLAN_EC = "#FFF4D6", "#D4A017"
LINE = "#333333"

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







T = {
 "ja": dict(
  p1="1. 準備", p2="2. コアごとの処理（1ファイル = 1コア）", p3="3. 出力",
  start="開始", end="終了",
  params=("解析パラメータ", "S2_params\nE, ν, R² ≥ 0.80, |Δφ| ≤ 30°\nLowAmp: RMSE ≤ 1.5 × 中央値"),
  files=("ファイル一覧と出力フォルダー", "フォルダー内の *.xlsx\nScreeningResults<日時>/ を作る"),
  mode="SectionsExcluded.mat\nがある？", modeno="無い → スクリーニング（対話）\n有る → 保存済みの判定を再適用（対話なし）",
  read=("データ読み込み", "列 A が 0 の行から 180 行\n1 mm 以下、中央値 + 10 mm 以上 → NaN"),
  fit=("測線ごとのロバストフィット", "d = C0 + a cos2θ + b sin2θ\n→ 2A, C0, φ, θmax = φ/2 と SE"),
  mima=("美間基準で判定（提案）", "Pass: R² ≥ 0.80 かつ |φ − φmed| ≤ 30°\nLowAmp（要判断）: R² < 0.80 でも\nRMSE ≤ 1.5 × 中央値（暫定ルール）\n自動では除外しない。救済ルールの本体は未決"),
  stack=("重み付きスタックと図1・図2", "Active 測線を重み付き平均 → フィット\n図1: 診断図 2×2、図2: スタック、結果表"),
  user="利用者の選択", excl="測線を除外", acc="確定 / コアを破棄",
  quit="Quit ボタン / STOP ファイル（確定済みのコアを保存）",
  cmp=("美間君の選択と比較", "SectionsExcludedmima2.mat がある場合"),
  fig3=("図3: 残差の極座標図", "重ね描きと測線ごと（赤 × = 重み < 0.05）\n低重み点のロール角をログに記録\n測線ごとに 180° 対の集中を判定\n→ コア写真で見るロール角を表示"),
  ok="OK to proceed\n/ Quit", next="OK → 次のコア", done="全コア終了 / Quit",
  save=("ファイル保存", "ScreeningResults<日時>/ に\nPNG（図1〜3）、Results.mat\nScreening_Log.md → .docx\nSectionsExcluded.mat\nResults_summary.xlsx"),
  todo="救済ルールの本体は未決（判断は利用者）"),
 "en": dict(
  p1="1. Preparation", p2="2. For each core (1 file = 1 core)", p3="3. Output",
  start="Start", end="End",
  params=("Parameters", "S2_params\nE, ν, R² ≥ 0.80, |Δφ| ≤ 30°\nLowAmp: RMSE ≤ 1.5 × median"),
  files=("Files and output folder", "*.xlsx in the folder\ncreate ScreeningResults<date-time>/"),
  mode="SectionsExcluded.mat\nexists?", modeno="No → screening (dialogs)\nYes → reapply saved decisions (no dialogs)",
  read=("Read data", "180 rows from column A = 0\n≤ 1 mm or ≥ median + 10 mm → NaN"),
  fit=("Robust fit per section", "d = C0 + a cos2θ + b sin2θ\n→ 2A, C0, φ, θmax = φ/2 and SE"),
  mima=("Mima's criteria (proposed)", "Pass: R² ≥ 0.80 and |φ − φmed| ≤ 30°\nLowAmp (to be judged): R² < 0.80 but\nRMSE ≤ 1.5 × median (provisional rule)\nnever excluded automatically;\nthe rescue rule itself is not decided"),
  stack=("Weighted stack, Figs 1 and 2", "weighted mean of active sections → fit\nFig. 1: 2×2 diagnostics; Fig. 2: stack; table"),
  user="User choice", excl="Exclude section(s)", acc="Accept / Discard core",
  quit="Quit button / STOP file (saves finished cores)",
  cmp=("Compare with Mima's choice", "if SectionsExcludedmima2.mat exists"),
  fig3=("Fig. 3: residual polar plots", "overlaid and per section (red × = w < 0.05)\nroll angles of low-weight points in the log\n180° pairs checked for each section\n→ roll angles to check in the core photo"),
  ok="OK to proceed\n/ Quit", next="OK → next core", done="all cores done / Quit",
  save=("Save files", "in ScreeningResults<date-time>/\nPNG (Figs 1–3), Results.mat\nScreening_Log.md → .docx\nSectionsExcluded.mat\nResults_summary.xlsx"),
  todo="The rescue rule itself is not decided (the user judges)"),
}


def ppt(lang, path):
    t = T[lang]
    f = FC(13.33, 7.5, 18, 14, 18, 13)
    f.panel(0.08, 0.08, 4.0, 4.6, t["p1"])
    f.panel(0.08, 4.78, 4.0, 2.64, t["p3"])
    f.panel(4.22, 0.08, 9.03, 7.34, t["p2"])
    cx = 2.08
    f.box2(cx, 0.68, 1.4, 0.4, t["start"], term=True)
    f.box2(cx, 1.58, 3.6, 1.2, *t["params"])
    f.box2(cx, 2.8, 3.75, 0.95, *t["files"])
    f.hexa(cx, 3.75, 3.2, 0.62, t["mode"])
    f.note(cx, 4.09, t["modeno"])
    f.arrow([(cx, 0.88), (cx, 0.98)]); f.arrow([(cx, 2.18), (cx, 2.325)]); f.arrow([(cx, 3.275), (cx, 3.44)])
    f.arrow([(cx + 1.6, 3.75), (4.32, 3.75), (4.32, 1.0), (4.7, 1.0)])
    a = 6.65; wa = 3.9
    f.box2(a, 1.0, wa, 0.95, *t["read"])
    f.box2(a, 2.12, wa, 1.0, *t["fit"])
    f.box2(a, 3.72, wa + 0.5, 1.9, *t["mima"])
    f.box2(a, 5.27, wa + 0.4, 1.0, *t["stack"])
    f.hexa(a, 6.45, 2.4, 0.62, t["user"])
    f.arrow([(a, 1.475), (a, 1.62)]); f.arrow([(a, 2.62), (a, 2.77)]); f.arrow([(a, 4.67), (a, 4.77)])
    f.arrow([(a, 5.77), (a, 6.14)])
    f.arrow([(a - 1.2, 6.45), (4.45, 6.45), (4.45, 2.12), (a - wa / 2, 2.12)], t["excl"], (4.52, 5.97))
    f.arrow([(a, 6.76), (a, 7.05), (4.32, 7.05), (4.32, 5.9), (3.855, 5.9)])
    f.ax.lines[-1].set_linestyle("--")
    f.ax.text(5.9, 7.05, t["quit"], fontsize=f.fsm, ha="center", va="center", bbox=dict(fc=PANEL_FC, ec="none", pad=1.5))
    b = 11.1
    f.box2(b + 0.15, 6.45, 3.6, 0.9, *t["cmp"])
    f.box2(b, 4.55, 4.05, 1.85, *t["fig3"])
    f.hexa(b, 2.65, 2.5, 0.75, t["ok"])
    f.arrow([(a + 1.2, 6.45), (b - 1.65, 6.45)], t["acc"], (8.5, 6.72), ha="center")
    f.arrow([(b, 6.0), (b, 5.475)]); f.arrow([(b, 3.625), (b, 3.025)])
    f.arrow([(b, 2.275), (b, 1.0), (a + wa / 2, 1.0)], t["next"], (9.6, 0.78), ha="center")
    f.arrow([(b + 1.25, 2.65), (13.05, 2.65), (13.05, 7.3), (4.2, 7.3), (4.2, 6.6), (3.855, 6.6)],
            t["done"], (11.0, 7.3), ha="center")
    f.box2(cx, 6.04, 3.55, 1.58, *t["save"])
    f.box2(cx, 7.13, 1.4, 0.36, t["end"], term=True)
    f.arrow([(cx, 6.83), (cx, 6.95)])
    f.save(path)


def word(lang, path):
    t = T[lang]
    f = FC(6.3, 9.0, 11, 9, 11, 8.5)
    f.panel(0.05, 0.05, 6.2, 2.0, t["p1"])
    f.panel(0.05, 2.15, 6.2, 5.5, t["p2"])
    f.panel(0.05, 7.75, 6.2, 1.2, t["p3"])
    f.box2(1.6, 0.5, 0.9, 0.28, t["start"], term=True)
    f.box2(1.6, 1.25, 2.9, 0.88, *t["params"])
    f.box2(4.7, 0.62, 2.9, 0.62, *t["files"])
    f.hexa(4.7, 1.38, 2.3, 0.44, t["mode"])
    f.note(4.7, 1.63, t["modeno"])
    f.arrow([(1.6, 0.64), (1.6, 0.81)])
    f.arrow([(3.05, 1.25), (3.15, 1.25), (3.15, 0.62), (3.25, 0.62)])
    f.arrow([(4.7, 0.93), (4.7, 1.16)])
    f.arrow([(5.85, 1.38), (6.15, 1.38), (6.15, 2.1), (3.15, 2.1), (3.15, 2.54)])
    a, wa = 1.8, 3.0
    f.box2(a, 2.86, wa, 0.64, *t["read"])
    f.box2(a, 3.78, wa, 0.7, *t["fit"])
    f.box2(a, 5.0, wa + 0.1, 1.28, *t["mima"])
    f.box2(a, 6.22, wa, 0.72, *t["stack"])
    f.hexa(a, 7.2, 1.8, 0.42, t["user"])
    for y0, y1 in [(3.18, 3.43), (4.13, 4.36), (5.64, 5.86), (6.58, 6.99)]:
        f.arrow([(a, y0), (a, y1)])
    f.arrow([(a - 0.9, 7.2), (0.16, 7.2), (0.16, 3.78), (a - wa / 2, 3.78)], t["excl"], (0.22, 6.75))
    f.arrow([(a, 7.41), (a, 8.02)])
    f.ax.lines[-1].set_linestyle("--")
    f.note(a + 0.08, 7.5, t["quit"], ha="left")
    b, wb = 4.75, 2.75
    f.box2(b, 7.2, wb, 0.5, *t["cmp"])
    f.box2(b, 5.65, wb, 1.25, *t["fig3"])
    f.hexa(b, 4.15, 1.7, 0.48, t["ok"])
    f.arrow([(a + 0.9, 7.2), (b - wb / 2, 7.2)])
    f.note(3.05, 6.72, t["acc"].replace(" / ", " /\n"))
    f.arrow([(b, 6.95), (b, 6.275)]); f.arrow([(b, 5.025), (b, 4.39)])
    f.arrow([(b, 3.91), (b, 2.86), (a + wa / 2, 2.86)], t["next"], (b - 0.6, 2.68), ha="center")
    f.arrow([(b + 0.85, 4.15), (6.15, 4.15), (6.15, 7.7), (4.3, 7.7), (4.3, 8.02)], t["done"], (5.2, 7.7), ha="center")
    sv = t["save"][1].replace("\nPNG", " PNG").replace("Results.mat\n", "Results.mat,\n").replace("\nSectionsExcluded.mat\n", ", SectionsExcluded.mat,\n")
    f.box2(2.75, 8.45, 4.0, 0.86, t["save"][0], sv)
    f.box2(5.55, 8.45, 0.85, 0.28, t["end"], term=True)
    f.arrow([(4.75, 8.45), (5.125, 8.45)])
    f.save(path)
if __name__ == "__main__":
    import sys; out = sys.argv[1]
    for lang in ("ja", "en"):
        ppt(lang, f"{out}/S2_Flowchart_screening_ppt_{lang}.png")
        word(lang, f"{out}/S2_Flowchart_screening_word_{lang}.png")
