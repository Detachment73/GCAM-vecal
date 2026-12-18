import pandas as pd
import os

# 定义目录
csv_dir = "../csv"
csv_output_dir = "../inst/extdata/energy"

# 确保输出目录存在
os.makedirs(csv_output_dir, exist_ok=True)

# 输入文件路径
stock_path = os.path.join(csv_dir, "stock.csv")
energy_share_path = os.path.join(csv_dir, "energy_share.csv")
prebuilt_path = os.path.join(csv_dir, "Prebuilt.csv")

# 检查文件是否存在
for path in [stock_path, energy_share_path, prebuilt_path]:
    if not os.path.exists(path):
        raise FileNotFoundError(f"File not found: {path}")

# 读取数据，添加 comment='#' 忽略注释行
stock = pd.read_csv(stock_path, comment='#')
energy_share = pd.read_csv(energy_share_path, comment='#')
prebuilt = pd.read_csv(prebuilt_path, comment='#')

# 重命名列
if "value" in stock.columns:
    stock = stock.rename(columns={"value": "veh_value"})
else:
    stock.columns.values[2] = "veh_value"   # 按位置重命名第三列

if "value" in prebuilt.columns:
    prebuilt = prebuilt.rename(columns={"value": "target_value"})
else:
    prebuilt.columns.values[2] = "target_value"

# 合并 stock 和 energy_share，计算能源消费量
df_calc = pd.merge(stock, energy_share, on=["rev.mode", "rev_size.class"])
df_calc["value"] = (
    df_calc["veh_value"] *
    df_calc["annual"] *
    df_calc["cal"] *
    df_calc["share"] *
    df_calc["intensity"] *
    1e-6
)

# 选择需要的列
L154_energy_cal_china = df_calc[
    ["rev.mode", "rev_size.class", "UCD_technology", "minicam.energy.input", "value"]
]

# ---------- 输出第一个 CSV（带注释头） ----------
output_path1 = os.path.join(csv_output_dir, "L154.enenrgy_cal_china.csv")
col_types1 = "ccccn"  # 前四列字符，最后一列数值
header1 = (
    f"# File: L154.enenrgy_cal_china.csv\n"
    f"# Title: China road transportation energy by technology and fuel\n"
    f"# Source: calculated from stock vehicle numbers and energy shares\n"
    f"# Units: EJ\n"
    f"# Column types: {col_types1}\n"
    f"# ----------\n"
)
with open(output_path1, "w", encoding="utf-8") as f:
    f.write(header1)
    L154_energy_cal_china.to_csv(f, index=False, sep=",", lineterminator="\n")

# 按燃料汇总，并与目标值比较
energy_sum = L154_energy_cal_china.groupby("minicam.energy.input", as_index=False)["value"].sum()
energy_sum.columns = ["minicam.energy.input", "calculated_value"]

energy_diff = pd.merge(energy_sum, prebuilt, on="minicam.energy.input")
energy_diff["difference"] = energy_diff["calculated_value"] - energy_diff["target_value"]
energy_diff = energy_diff[
    ["minicam.energy.input", "fuel", "calculated_value", "target_value", "difference"]
]

# ---------- 输出第二个 CSV（带注释头） ----------
output_path2 = os.path.join(csv_output_dir, "L154.energy_diff_china.csv")
col_types2 = "ccnnn"  # 前两列字符，后三列数值
header2 = (
    f"# File: L154.energy_diff_china.csv\n"
    f"# Title: Difference between calculated and target China road transport energy by fuel\n"
    f"# Source: calculated minus Prebuilt target\n"
    f"# Units: EJ\n"
    f"# Column types: {col_types2}\n"
    f"# ----------\n"
)
with open(output_path2, "w", encoding="utf-8") as f:
    f.write(header2)
    energy_diff.to_csv(f, index=False, sep=",", lineterminator="\n")

print("已完成：")
print(f"  - {output_path1}")
print(f"  - {output_path2}")