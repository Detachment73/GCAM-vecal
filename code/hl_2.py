import pandas as pd
import os

# 定义目录
csv_dir = "../csv"
csv_output_dir = "../inst/extdata/energy"

# 确保输出目录存在
os.makedirs(csv_output_dir, exist_ok=True)

# 输入文件路径
road_raw_path = os.path.join(csv_output_dir, "L154.enenrgy_cal_china.csv")
size_share_map_path  = os.path.join(csv_dir, "size_share.csv")
non_road_path = os.path.join(csv_dir, "asr.csv")
tech_map_path = os.path.join(csv_dir, "tech.csv")
fuel_map_path = os.path.join(csv_dir, "fuel.csv")

# 检查文件是否存在
for path in [road_raw_path, size_share_map_path, non_road_path, tech_map_path, fuel_map_path]:
    if not os.path.exists(path):
        raise FileNotFoundError(f"File not found: {path}")

# 读取数据（注意：road_raw 现在有注释头，所以仍要加 comment='#'）
road_raw = pd.read_csv(road_raw_path, comment='#')
size_share_map  = pd.read_csv(size_share_map_path, comment='#')
non_road = pd.read_csv(non_road_path, comment='#')
tech_map = pd.read_csv(tech_map_path, comment='#')
fuel_map = pd.read_csv(fuel_map_path, comment='#')

# ---------------------------------------------------------------------
# 道路数据拆分
# ---------------------------------------------------------------------
split_rows = road_raw.merge(
    size_share_map,
    on=["rev.mode", "rev_size.class", "UCD_technology", "minicam.energy.input"],
    how="inner"
)
split_rows["value"] = split_rows["value"] * split_rows["sub_share"]
split_rows["rev_size.class"] = split_rows["mode"]
split_rows = split_rows[["rev.mode", "rev_size.class", "UCD_technology", "minicam.energy.input", "value"]]

merged_all = road_raw.merge(
    size_share_map,
    on=["rev.mode", "rev_size.class", "UCD_technology", "minicam.energy.input"],
    how="left",
    indicator=True
)
non_split_rows = merged_all[merged_all["_merge"] == "left_only"].copy()
non_split_rows = non_split_rows[["rev.mode", "rev_size.class", "UCD_technology", "minicam.energy.input", "value"]]

L154_energy_cal_china_split = pd.concat([non_split_rows, split_rows], ignore_index=True)
L154_energy_cal_china_split = L154_energy_cal_china_split.sort_values(
    by=["rev.mode", "rev_size.class", "UCD_technology", "minicam.energy.input"]
).reset_index(drop=True)

# ---------- 输出第一个 CSV（带注释头） ----------
output_split_path = os.path.join(csv_output_dir, "L154.enenrgy_cal_china_split.csv")
col_types_split = "ccccn"
header_split = (
    f"# File: L154.enenrgy_cal_china_split.csv\n"
    f"# Title: China road transportation energy by detailed vehicle subtype\n"
    f"# Source: split from L154.enenrgy_cal_china using size_share.csv shares\n"
    f"# Units: EJ\n"
    f"# Column types: {col_types_split}\n"
    f"# ----------\n"
)
with open(output_split_path, "w", encoding="utf-8") as f:
    f.write(header_split)
    L154_energy_cal_china_split.to_csv(f, index=False, sep=",", lineterminator="\n")

# ---------------------------------------------------------------------
# 合并道路与非道路数据
# ---------------------------------------------------------------------
road_with_sector = L154_energy_cal_china_split.copy()
road_with_sector["UCD_sector"] = road_with_sector["rev.mode"].apply(
    lambda x: "Freight" if x == "Truck" else "Passenger"
)

non_road_clean = non_road[
    ["UCD_sector", "rev.mode", "rev_size.class", "UCD_technology", "minicam.energy.input", "value"]
].copy()

combined = pd.concat([road_with_sector, non_road_clean], ignore_index=True)
combined = combined.sort_values(
    by=["rev.mode", "rev_size.class", "UCD_technology", "minicam.energy.input"]
).reset_index(drop=True)

combined = combined.rename(columns={"rev_size.class": "size.class"})

# ---------------------------------------------------------------------
# 添加技术和燃料信息
# ---------------------------------------------------------------------
tech_lookup = tech_map[
    ["UCD_sector", "rev.mode", "size.class", "iso", "mode", "UCD_category", "rev_size.class", "sce"]
].drop_duplicates()

combined = combined.merge(
    tech_lookup,
    on=["UCD_sector", "rev.mode", "size.class"],
    how="left"
)

combined = combined.merge(
    fuel_map,
    on="UCD_technology",
    how="left"
)

# ---------------------------------------------------------------------
# 计算 UCD_value 和 UCD_share
# ---------------------------------------------------------------------
combined["UCD_value"] = combined.groupby(["UCD_category", "minicam.energy.input"])["value"].transform("sum")
combined["UCD_share"] = combined.apply(
    lambda row: 0 if row["UCD_value"] == 0 else row["value"] / row["UCD_value"],
    axis=1
)

# ---------- 输出中间检查文件（带注释头） ----------
check_path = os.path.join(csv_output_dir, "L154.transport_cal_china_split_check.csv")
col_types_check = "ccccncccccc"  # 共12列，暂时按实际列数调整（此处未列出全部，需根据实际列数）
# 由于检查文件列很多，建议自动生成 Column types
check_cols = list(combined.columns)
col_types_check = ''.join(['c' if str(dtype) != 'float64' and str(dtype) != 'int64' else 'n'
                           for dtype in combined.dtypes.values])
header_check = (
    f"# File: L154.transport_cal_china_split_check.csv\n"
    f"# Title: Intermediate check file for transport split\n"
    f"# Source: combined road and non-road with UCD values\n"
    f"# Units: mixed\n"
    f"# Column types: {col_types_check}\n"
    f"# ----------\n"
)
with open(check_path, "w", encoding="utf-8") as f:
    f.write(header_check)
    combined.to_csv(f, index=False, sep=",", lineterminator="\n")

# ---------------------------------------------------------------------
# 输出最终表
# ---------------------------------------------------------------------
final_columns = [
    "iso", "UCD_sector", "mode", "size.class", "UCD_technology", "UCD_fuel",
    "UCD_category", "fuel", "UCD_share", "rev.mode", "rev_size.class", "sce"
]

# 先排序
combined_sorted = combined.sort_values(
    by=["rev.mode", "rev_size.class", "UCD_technology", "minicam.energy.input"]
).reset_index(drop=True)

# 选择最终列
L154_transport_cal_china_split = combined_sorted[final_columns]

# ---------- 输出最终 CSV（带注释头） ----------
output_final_path = os.path.join(csv_output_dir, "L154.transport_cal_china_split.csv")
col_types_final = "ccccccccnccc"  # 8个字符，1个数值，3个字符
header_final = (
    f"# File: L154.transport_cal_china_split.csv\n"
    f"# Title: China transportation energy by detailed vehicle subtype with UCD share\n"
    f"# Source: combined road and non-road transport energy\n"
    f"# Units: Unitless (share)\n"
    f"# Column types: {col_types_final}\n"
    f"# ----------\n"
)
with open(output_final_path, "w", encoding="utf-8") as f:
    f.write(header_final)
    L154_transport_cal_china_split.to_csv(f, index=False, sep=",", lineterminator="\n")

print("已完成：")
print(f"  - {output_split_path}")
print(f"  - {check_path}")
print(f"  - {output_final_path}")