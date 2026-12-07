# Session 2 "Single-core section screening"

## Goal of this session

One DCDA core gives several sections (cross-sections along the core axis). In this session, we fit each section, look at the results and the residuals, and decide which sections to use. The software does not exclude sections automatically. You decide, and the software records your reasons and the results before and after each exclusion. The goal is a procedure that gives the same result when another person analyses the same core.

The DCDA value is the differential stress (the difference between the maximum and minimum principal stresses) in the plane normal to the borehole axis (Funato and Ito, 2017).

## File names

Every file name starts with `S2_`, the number of the session. Files of different sessions therefore have different names, even if you copy them into one folder.

| Start of the name | Meaning |
| --- | --- |
| `S2_Main_…` | main code of this session. Use it also for your own data |
| `S2_Util_…` | optional tools (CSV → XLSX, drawing Figure 3 again) |
| `S2_params.m` | parameter file. Change values only in this file |
| `S2_Sub_…` | functions called by the main code. You do not need to open them |

Earlier versions (until November 2026) used the same names, such as `course_params.m`, in more than one session. If an old folder is still on the MATLAB path, MATLAB may silently use an old file. Remove old folders from the path (**Home > Set Path**), or delete them.

## Step 1 (optional): `S2_Util_csv_to_xlsx.m`

The measurement system writes one CSV file for each section. The screening code needs one XLSX file for each core. This script collects the CSV files into XLSX files.

1. Put the CSV files in the `source_csv` folder. File names must be `sample-line.csv` (for example `Synthetic_47mm-3.csv`).
2. Run `S2_Util_csv_to_xlsx`.
3. The XLSX files are written to the `output_xlsx` folder, one file for each sample. Column A is the rotation angle (0, 2, …, 358 deg from row 5). Columns B, C, … are the sections in the order of the line numbers.

The script also removes blank rows, reads both Shift_JIS and UTF-8 files, and handles repeated line numbers (for example `-3` and `-03`). A log file `YYYYMMDDhhmmss_csv_to_xlsx.txt` is written to the current folder. See `S2_Flowchart_csv_to_xlsx_ppt_en.png`.

The folder already contains `Synthetic_47mm.xlsx`, made from the CSV files in `source_csv`. You can skip this step in the course.

## Step 2: `S2_Main_screening.m`

This is the main script of this session. It analyses all `*.xlsx` files (1 file = 1 core) in the current folder. See `S2_Flowchart_screening_ppt_en.png`.

1. Open `S2_params.m` and check Young's modulus `P.E` and Poisson's ratio `P.nu`. The default values are for Witwatersrand quartzite (70 GPa and 0.20). Change them for your rock.
2. Run `S2_Main_screening`. Type your name when you are asked.
3. For each core, three windows open: Figure 1 (2 × 2 diagnostics), Figure 2 (weighted stack) and a dialog with the table of sections.
   - Each section is fitted with d(θ) = C0 + a cos 2θ + b sin 2θ (robust fit). The table gives 2A (= dmax − dmin), differential stress, phase, adjusted R², RMSE and the result of Mima's criteria (proposed): Pass = adjusted R² ≥ 0.80 and |φ − φmed| ≤ 30°.
   - "LowAmp" means that R² is low but the scatter is not larger than usual: the amplitude is small. Such sections can still carry information on the stress directions (see Session 1). Look at them before you exclude them.
   - To exclude sections, select their rows and press [Exclude selected], then give a reason. The fit and the figures are made again. Press [Accept] when you are satisfied, or [Discard core].
4. Figure 3 (residual polar plots) opens. Red × marks readings with very small robust weight. When such points of one section lie at two roll angles about 180° apart, the log gives these angles: look at the core photograph there (a local feature on the core surface is possible). Press [OK to proceed] for the next core, or [Quit].
5. All results are written to a new folder `ScreeningResultsYYYYMMDDhhmm`:
   - `Screening_Log.md` (and `.docx` if pandoc is installed): figures, tables, your decisions and reasons. An appendix at the end explains every value.
   - `SectionsExcluded.mat`: your decisions
   - `Results.mat`, `Results_summary.xlsx` (one row for each core), PNG files of Figures 1–3

To stop: press [Quit] in a dialog, or put an empty file named `STOP` in the current folder. The results of the finished cores are saved.

To apply the same decisions again (for example after you change E or ν): copy `SectionsExcluded.mat` from the results folder to the current folder and run the script again. It then runs without dialogs.

## Points to observe

- Compare 2A and the direction of dmax (θmax) between sections. Sections spread along the core give more independent information than adjacent ones.
- The standard error of the stack shows only the noise within the sections. The differences between sections are usually much larger. Use the standard deviation between sections divided by √n as the uncertainty of the core result.
- Compare your decisions with those of another participant for the same core.

## Code in the folder

### Scripts that you run

- `S2_Util_csv_to_xlsx.m`: CSV files → one XLSX file for each sample (Step 1)
- `S2_Main_screening.m`: screening of all cores in the current folder (Step 2)
- `S2_Util_residual_polar.m`: draws Figure 3 again from a saved `Residual_<core>.mat` file (optional)

### Parameter file

- `S2_params.m`: rock properties, Mima's criteria, rules for bad values and flags, window positions

### Functions called by `S2_Main_screening.m`

- `S2_Sub_read_core.m`: reads one XLSX file (180 rows from the row where column A = 0) and sets bad values to NaN
- `S2_Sub_fit_core.m`: robust fit of each section, Mima's criteria, LowAmp flag, mean and standard deviation between sections
- `S2_Sub_sine_params.m`: 2A, φ, θmax and their standard errors from the fitted coefficients
- `S2_Sub_stack.m`: weighted stack of the active sections
- `S2_Sub_plot_core.m`: Figure 1
- `S2_Sub_plot_stack.m`: Figure 2
- `S2_Sub_residual_figs.m`: Figure 3 and the 180° pair check for each section
- `S2_Sub_arrange_figures.m`: places the windows of Figure 3 on one screen (Figure 3b, each section, on the left; Figure 3a, all sections, at the top right; the [OK to proceed] dialog at the bottom right)
- `S2_Sub_section_table.m`: table of sections for the dialog and the log
- `S2_Sub_load_exclusions.m`: reads saved decisions (`SectionsExcluded.mat`)
- `S2_Screening_Log_Appendix.md`: appendix added to every log (must be in the same folder)

### Data

- `Synthetic_47mm.xlsx`: example core (synthetic data, 47 mm diameter, 5 sections). The values are not measured: they were made from a sine curve and random noise of the size seen in real readings (`synthetic_data_tool/make_synthetic_core.py`). Section 2 has a phase far from the others, section 4 has a local feature at two roll angles 180° apart, and section 5 has a small amplitude (LowAmp). Section 3 has a missing value and a blank row, as real CSV files sometimes have
- `source_csv/`: the CSV files of the same core

### Flowcharts

- `S2_Flowchart_screening_ppt_en.png` / `_ja.png`: `S2_Main_screening.m`
- `S2_Flowchart_csv_to_xlsx_ppt_en.png` / `_ja.png`: `S2_Util_csv_to_xlsx.m`

## Requirements

MATLAB R2020b or later (the code uses `subtitle`, `tiledlayout` and `exportgraphics`) with the Statistics and Machine Learning Toolbox (for `fitlm` and `predict`). MATLAB Online Basic includes this toolbox. The code was run on MATLAB R2026a.

## License

- Code (`.m`, `.mlx` and other program files): MIT License. See `S2_LICENSE` (the same as `LICENSE` of the repository).
- Text, figures and data (`.md`, `.png`, `.csv`, `.xlsx`): Creative Commons Attribution 4.0 International (CC BY 4.0). See `LICENSE-CC-BY-4.0`.
- The material is provided "as is", without warranty of any kind. Do not base decisions on mine safety on the results of this code alone. See README.md of the repository.

## References

- Funato, A. and Ito, T. (2017) A new method of diametrical core deformation analysis for in-situ stress measurements. Int. J. Rock Mech. Min. Sci. 91:112–118. doi:10.1016/j.ijrmms.2016.11.002
- Ogasawara, H. et al. (2024) Mater. Trans. 65(7):817–823, doi:10.2320/matertrans.MT-Z2024004
- Huber, P. J. and Ronchetti, E. M. (2009) Robust Statistics, 2nd ed. Wiley. doi:10.1002/9780470434697
