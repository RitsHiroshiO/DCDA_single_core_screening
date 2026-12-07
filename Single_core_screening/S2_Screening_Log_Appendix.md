
---

# Appendix: how to read this log

This appendix is added automatically to every screening log. It explains the abbreviations, how each value is obtained, the screening criteria and the references.

**This software does not decide automatically which sections to exclude. The user judges, and the software records the grounds of the judgement and the results before and after the exclusion.** Mima's criteria are a proposal for an area where no established criteria exist; they are shown as material for the judgement.

## 1. Measurement and model

The DCDA (Diametrical Core Deformation Analysis; Funato and Ito, 2017) measures the core diameter d (shade width) while the core is rotated. Each core section gives 180 readings at rotation angles θ = 0, 2, …, 358 deg. Each section is fitted with

d(θ) = C0 + a cos 2θ + b sin 2θ = C0 + A cos(2θ − φ)

so that dmax − dmin = 2A, and dmax lies at θmax = φ/2. Assuming an isotropic, linear elastic core that expanded only elastically after it was cut free from the rock mass, the differential stress perpendicular to the core axis is

SHmax − Shmin = (2A / C0) · E / (1 + ν)

where E is Young's modulus and ν is Poisson's ratio. The values of E and ν are set in `S2_params.m` (default: E = 70 GPa, ν = 0.20 for Witwatersrand quartzite; Ogasawara et al., 2024). Change them for other rock types; dSig in this log scales directly with E/(1 + ν).

## 2. Abbreviations in the tables

| Term | Meaning | Unit |
| --- | --- | --- |
| Sec | Section number (column order in the Excel file) | – |
| Status | Active = used; Excluded = removed by the user; NoData = fewer than 5 valid readings | – |
| Pass | Yes = the section meets Mima's criteria (proposed; Section 4); LowAmp = Adj. R2 below the criterion but small amplitude, to be judged by the user | – |
| N (bad) | Number of readings used in the fit (number of readings set to NaN as bad values) | – |
| Dia. dev. | C0 of the section minus the mean C0 of the active sections (recorded; its cause is not interpreted) | µm |
| C0 | DC offset of the fit = mean diameter of the section | mm |
| 2A | dmax − dmin, the full amplitude of the sinusoid | µm |
| dSig | SHmax − Shmin from Section 1 | MPa |
| phi (φ) | Phase of the 2θ sinusoid | deg |
| phi_med | Median φ of the active sections (after phase alignment) | deg |
| dPhi | φ − phi_med | deg |
| thetaMax | Rotation angle of dmax = φ/2 (0–180 deg) | deg |
| Adj. R2 | Adjusted coefficient of determination of the fit | – |
| RMSE | Root-mean-square error of the fit | µm |
| ± | Standard error (SE) for Stack and for each section; standard deviation between sections for the Active and Pass rows | – |
| Stack | Fit to the weighted stack of all active sections (Section 3) | – |
| Funato-Ito method | Mean ± standard deviation of per-section Δd (= 2A) and α (= thetaMax) | µm, deg |
| Active / Pass rows | Mean ± standard deviation over the active sections / over the sections that pass Mima's criteria | – |

## 3. How the values are obtained

1. **Bad values.** Readings ≤ 1 mm, or ≥ 10 mm above the median of the core, are set to NaN before fitting (communication errors etc.).
2. **Robust fit of each section.** `fitlm` (MATLAB) with `RobustOpts = 'on'`: iteratively reweighted least squares with Tukey's bisquare weights (tuning constant 4.685). Readings far from the fitted curve get small weights, so isolated outliers do not bias the fit (Huber and Ronchetti, 2009).
3. **Standard errors.** The SEs of 2A and φ are propagated from the covariance matrix of the fitted coefficients a and b.
4. **Phase alignment.** φ values are made continuous across 0/360 deg by cutting the circle at the largest gap between the phases of the sections.
5. **Two ways to combine the sections.** Funato and Ito use two ways: (a) the mean of the per-section values, and (b) averaging the diameters for each angle and then fitting. The log gives both:
   - **Funato-Ito method (a).** Mean ± standard deviation of the per-section Δd (= 2A) and α (= thetaMax), for the Pass sections and for the Active sections.
   - **Weighted stack (b).** For each angle, the strains (d − C0)/C0 of the active sections are averaged with the robust weights of each reading, and the stack is fitted again in the same way. Using strain instead of diameter makes the result robust to changes of the mean diameter between sections, and the robust weights reduce the bias from outliers. 2A and C0 of the stack are converted to mm with the mean C0 of the active sections.
6. **Mean diameter between sections.** The standard deviation and the range of C0 between the active sections are recorded. Mean diameters often differ between sections while the amplitudes are similar; the cause is not known and is not interpreted in this log. If the amplitudes and the directions of dmax agree, the sections can be used even when the mean diameter changes.

## 4. Screening criteria and how to judge

**Mima's criteria (proposed)** (Ogasawara et al., 2024). A section passes when both conditions hold:

- Adj. R2 ≥ 0.80
- |dPhi| ≤ 30 deg. dPhi is a phase of 2θ, so this is ±15 deg in the direction of dmax.

**Other values to look at.** These are guides, not fixed thresholds:

- **Dia. dev.** Recorded for each section. A clear difference from the other sections is a reason to look at the raw data and the core; it is not by itself a reason to exclude the section.
- **RMSE and N (bad).** A section with a larger RMSE or many bad values than the others of the same core deserves a look at its raw data. In a high-quality core (19 sections, 63 mm diameter), most sections had an RMSE of 2.7–5.2 µm, and the three most scattered sections had 6.5–10.9 µm.
- **SE of 2A.** In the same core the SE of 2A was 0.6–1.1 µm for most sections. SEs much larger than this indicate a noisy section.
- **Low-amplitude sections.** When the true 2A is close to zero (differential stress close to zero), Adj. R2 is low even for a perfect measurement, and φ is poorly constrained. Such sections can fail Mima's criteria although they still carry information: a near-zero amplitude constrains the directions of the principal stresses (see Session 1). They are therefore not dropped by R2 alone. Until a rescue rule is decided, a section is flagged **LowAmp (to be judged)** when Adj. R2 < 0.80 but its RMSE is not more than 1.5 times the median RMSE of the active sections of the core (provisional rule; `P.lowAmpRMSE`). The flag never excludes a section.

**Uncertainty of the core result.** The SE of the stack only reflects the noise within the sections. Differences between sections are usually much larger (in the example core, the standard deviation of 2A between sections was about 21 times the SE of one section). Report the standard deviation between the Pass sections divided by √n as the uncertainty of the core result. In the example core, 4–5 sections gave 2A within 10 %, about 15 sections within 5 %, and 6–8 sections gave θmax within 2 deg. Sections spread along the core give more independent information than adjacent ones.

**Figure 1 (≈ Graph A of Funato and Ito).** The lower panels show 2A, C0 deviation, φ and Adj. R2 against the section number, or against the axial distance z = (section number − 1) × spacing when `P.secSpacing` is set.

**Figure 3: residual polar plots.** For each core the log shows two figures: all sections overlaid, and one panel per section. The dotted circle is zero residual; points outside it are readings wider than the fit. Red × marks readings with robust weight < 0.05, and each panel gives the number of such points. The log lists their roll angles. The shade width is the distance between the two edges, so a single bump on the core surface appears at two roll angles about 180 deg apart. The check is made for each section separately. When at least 4 of the low-weight points of a section, and at least half of them, lie within a 30-deg window (mod 180 deg) on both halves of the circle, the log shows the section, the two ranges of roll angles (for example "Sec 1: … roll angles 64–94 and 244–274 deg") and "possible local feature on the core surface (check the core photograph at these roll angles)" (provisional rule; `P.wCut`, `P.pairWindow`, `P.pairMinPts`, `P.pairMinFrac`). This is shown for the judgement only; no section is excluded automatically. The roll angle is counted from the first reading in steps of 2 deg.

**Record of the judgement.** For each core the log gives the excluded sections, the reason (the criterion that was not met, or visual judgement), the person who judged and the date. Sections not shown in Figure 3 are listed with the same information.

## 5. Files written by the screening

All files are written to a new folder `ScreeningResultsYYYYMMDDhhmm` (date and time of the run) under the work folder.

| File | Content |
| --- | --- |
| `<core>_iterN.png` | Figure 1 (2 × 2 diagnostics) of iteration N |
| `<core>_iterN_stack.png` | Figure 2 (weighted stack) of iteration N |
| `<core>_residual_all.png` | Figure 3a (residuals of all sections overlaid) |
| `<core>_residual_sections.png` | Figure 3b (residuals of each section) |
| `Screening_Log.md` / `.docx` | This log |
| `SectionsExcluded.mat` | Excluded sections of each core, with reason, operator and date (to reapply the decisions, copy it to the work folder and run the screening again) |
| `SectionsExcluded_partial.mat` | Same, when the user stopped before the last core |
| `Results.mat`, `Results_summary.xlsx` | All results; one row per core |
| `For_Residual_Analysis_YYYYMMDD/Residual_<core>.mat` | The `fitlm` models of each section, for residual analysis |

## 6. References

- Funato, A. and Ito, T. (2017): A new method of diametrical core deformation analysis for in-situ stress measurements. *International Journal of Rock Mechanics and Mining Sciences*, 91, 112–118.
- Ogasawara, H., Mima, Y., Ishida, A., Mngadi, S., Higashi, M., Yabe, Y., Funato, A., Ito, T., Nakatani, M. and Durrheim, R. (2024): A trial evaluation of rock core DCDA absolute shear stress measurement for routine quantitative mining hazard assessment in deep underground high stress mines. *Materials Transactions*, 65(7), 817–823. doi:[10.2320/matertrans.MT-Z2024004](https://doi.org/10.2320/matertrans.MT-Z2024004). English version of the paper in *Journal of the Society of Materials Science, Japan*, 71 (2022) 259–265.
- Huber, P. J. and Ronchetti, E. M. (2009): *Robust Statistics*, 2nd ed. Wiley. doi:[10.1002/9780470434697](https://doi.org/10.1002/9780470434697).
- Bevington, P. R. and Robinson, D. K. (2003): *Data Reduction and Error Analysis for the Physical Sciences*, 3rd ed. McGraw-Hill.
