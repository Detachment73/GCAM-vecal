# Repository for GCAM-China-vehicle-calibration
This repository provides calibration of China's road mobile source vehicle stock for the year 2021, including different vehicle types. It also calibrates provincial shares.
> ⚠️ Notice
>
> The code in this repository is **not yet ready for public use**, as the associated paper has not been published.
> If you require access to the code, please send an email to detachment73@outlook.com.
## File Descriptions
> The Repository should be placed in gcamdata/
### code
> Run the three Python scripts in order: hl_1.py, hl_2.py, hl_3.py.After running, the output files will be saved to inst/extdata/energy/ and inst/extdata/gcam-china.

> upda.R - before running, rename the original PREBUILT_DATA.rda to PREBUILT_DATA1.rda.Place this file, together with zenergy_L154.transportation_UCD.R and zgcamchina_L154.Transport_china.R, into the R directory of gcamdata.
The modified A54.globaltranTech_shrwt_revised.csv should be placed in inst/extdata/energy/


### csv
> This folder contains all the CSV files used by the scripts.The modified A54.globaltranTech_shrwt_revised.csv should be placed in inst/extdata/energy/.

## License
> This work is distributed under the **Educational Community License, Version 2.0 (ECL‑2.0)**, consistent with the upstream GCAM‑data project.
See the [LICENSE](LICENSE) file for full license terms.

## Citation

> If you use this code in your research, please cite:

> ```bibtex
> @misc{huang2026gcamchinavehiclecalib,
  author = {Ning Wang},
  title = {GCAM-China-vehicle-calibration: Road transport calibration for GCAM‑China},
  year = {2026},
  publisher = {GitHub},
  howpublished = {\url{https://github.com/Detachment73/GCAM‑China‑vehicle‑calibration}},
  license = {ECL‑2.0}
}
