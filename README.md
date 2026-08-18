# Repository for gcam-china-vehicle-calibration
This repository provides calibration of China's road mobile source vehicle stock for the year 2021, including different vehicle types. It also calibrates provincial shares.
## File Descriptions
The Repository should be placed in gcamdata/
### code
Run the three Python scripts in order: hl_1.py, hl_2.py, hl_3.py.
After running, the output files will be saved to inst/extdata/energy/ and inst/extdata/gcam-china.

upda.R - before running, rename the original PREBUILT_DATA.rda to PREBUILT_DATA1.rda.Place this file, together with zenergy_L154.transportation_UCD.R and zgcamchina_L154.Transport_china.R, into the R directory of gcamdata.
The modified A54.globaltranTech_shrwt_revised.csv should be placed in inst/extdata/energy/


### csv
This folder contains all the CSV files used by the scripts.The modified A54.globaltranTech_shrwt_revised.csv should be placed in inst/extdata/energy/.

## License
This project is licensed under the MIT License. See the LICENSE file for details.

## Citation
If you use this code or data in your research, please cite:
[Ning Wang(s)]. (2026). gcam-china-vehicle-calibration. GitHub repository: https://github.com/your-repo-url