# SPDX-License-Identifier: MIT
"""Makes the synthetic example core Synthetic_47mm of Session 2 (5 CSV files in the format of the
measurement system, and the XLSX file that S2_Util_csv_to_xlsx.m makes from them).
Usage: python make_synthetic_core.py OUTDIR      (needs numpy and openpyxl)
The values are not measured: sine curve + AR(1) noise of the size seen in real readings."""
import sys, os, numpy as np, openpyxl
out = sys.argv[1]
def read_csv(p):
    raw = open(p, 'rb').read()
    try: txt = raw.decode('shift_jis'); enc = 'Shift_JIS'
    except UnicodeDecodeError: txt = raw.decode('utf-8'); enc = 'UTF-8'
    rows = []; nblank = 0
    for line in txt.replace('\r\n', '\n').split('\n'):
        if line == '': continue
        parts = line.split(',')
        a = parts[0].strip(); b = parts[1].strip() if len(parts) > 1 else ''
        if a == '' and b == '': nblank += 1; continue
        rows.append((a, b))
    return rows

def num(v):
    try: return float(v) if ('.' in v or 'e' in v.lower()) else int(v)
    except ValueError: return v

def write_xlsx(sname, csvs, out):
    entries = [read_csv(c) for c in csvs]
    maxr = max(len(e) for e in entries)
    wb = openpyxl.Workbook(); ws = wb.active; ws.title = sname[:31]
    for r in range(1, maxr + 1):
        c = ws.cell(row=r, column=1)
        c.value = (entries[0][0][0] or 'angle') if r == 1 else (None if r <= 4 else (r - 5) * 2)
    for col, rows in enumerate(entries, start=2):
        for r, (_, b) in enumerate(rows, start=1):
            if b != '': ws.cell(row=r, column=col).value = num(b) if r >= 5 else b
    wb.save(out)

# ---- synthetic core ----
os.makedirs(out + '/source_csv', exist_ok=True)
hdr34 = ['計測時間, 変位'.encode('shift_jis'), '(sec), (μｍ)'.encode('shift_jis')]   # rows 3 and 4 of the CSV files
rng = np.random.default_rng(20261204)
name = 'Synthetic_47mm'
C0 = 47.31200                      # mean diameter [mm]
# (2A [um], theta_max [deg], noise sigma [um], number of rows, start time offset [s], clock time)
sec = [(25.0, 22.0, 2.4, 206, 0.0000625, '10:02:11'),
       (21.0, 58.0, 3.0, 236, 0.0083125, '10:03:27'),   # phase far from the others (fails Mima's criteria)
       (24.0, 27.0, 2.8, 208, 0.0007500, '10:04:40'),   # missing value in row 5 and a blank row 7 (CSV quirks)
       (23.0, 18.0, 2.2, 206, 0.0083125, '10:05:52'),   # local feature at two roll angles 180 deg apart
       (7.0,  25.0, 2.3, 206, 0.0081875, '10:07:03')]   # small amplitude (LowAmp)
csvs = []
for k, (A2, thm, sig, n, t0, clock) in enumerate(sec, start=1):
    t = np.arange(n) * 0.25 + t0; t[0] = 0.0
    th = np.deg2rad(np.arange(n) * 2.0)
    e = np.zeros(n); w = rng.normal(0, sig * np.sqrt(1 - 0.6**2), n); e[0] = rng.normal(0, sig)
    for i in range(1, n): e[i] = 0.6 * e[i-1] + w[i]               # AR(1) noise like the real readings
    d_um = (A2 / 2) * np.cos(2 * (th - np.deg2rad(thm))) + e + rng.normal(0, 1.0)  # small offset between sections
    if k == 4:
        for c in (50, 140):                                          # rows of 100 and 280 deg
            d_um[c-1:c+2] += np.array([6.0, 12.0, 6.0])
    d = np.round((C0 + d_um / 1000) / 0.00005) * 0.00005
    lines = [('試料Ｎｏ.,%s-%d' % (name, k)).encode('shift_jis'), ('2026/12/01,%s' % clock).encode('shift_jis'), hdr34[0], hdr34[1]]
    for i in range(n):
        ts = '0' if i == 0 else ('%.7f' % t[i]).rstrip('0') if t[i] < 1 else ('%.5f' % t[i]).rstrip('0').rstrip('.')
        if k == 3 and i == 0: lines.append(b'0,'); continue        # time but no value
        lines.append(('%s,%s' % (ts, ('%.5f' % d[i]).rstrip('0'))).encode())
        if k == 3 and i == 1: lines.append(b',')                   # blank row (both columns empty)
    p = '%s/source_csv/%s-%d.csv' % (out, name, k)
    open(p, 'wb').write(b'\r\n'.join(lines) + b'\r\n'); csvs.append(p)
write_xlsx(name, csvs, '%s/%s.xlsx' % (out, name))
print('written', out)
