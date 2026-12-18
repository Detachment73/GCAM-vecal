import pandas as pd
import os

# 输入文件路径（根据实际目录调整）
nbs_path = "../csv/NBS_stock.csv"
avcz_path = "../csv/avcz.csv"
tech_path = "../csv/tech.csv"
fuel_path = "../csv/fuel.csv"
output_path = "../inst/extdata/gcam-china/provice_allocation.csv"

# 读取数据，忽略注释行
nbs = pd.read_csv(nbs_path, comment='#')
sb = pd.read_csv(sb_path, comment='#')
tech = pd.read_csv(tech_path, comment='#')
fuel = pd.read_csv(fuel_path, comment='#')

# 建立 avcz -> (mode, size.class) 映射
sb_map = sb.set_index("avcz")[["mode", "size.class"]].to_dict(orient="index")

# 建立 mode -> UCD_sector 映射（从 tech.csv 中去重，避免 size.class 不匹配问题）
mode_sector_map = tech[["mode", "UCD_sector"]].drop_duplicates().set_index("mode")["UCD_sector"].to_dict()

# 建立 UCD_technology -> (UCD_fuel, fuel) 映射
fuel_map = fuel.set_index("UCD_technology")[["UCD_fuel", "fuel"]].to_dict(orient="index")

# 为每个 NBS 车辆类别定义对应的技术列表（根据目标 CSV 内容）
tech_for_category = {
    "BusAll": ["Liquids", "BEV", "NG"],
    "LDV_4WCar": ["BEV", "NG", "Liquids"],
    "LDV_4WLarge Car and Truck": ["BEV", "Liquids", "NG"],
    "LDV_4WMini Car": ["BEV", "Liquids", "NG"],
    "TruckHeavy truck": ["Liquids", "BEV", "NG"],      # 新增 NG
    "TruckLight truck": ["Liquids", "NG", "BEV"],
    "TruckMedium truck": ["Liquids", "BEV", "NG"],    # 新增 NG
}

# 获取所有省份和车辆类别列
provinces = nbs["province"].tolist()
vehicle_cols = [c for c in nbs.columns if c != "province"]

# 生成结果行
rows = []
for prov in provinces:
    for col in vehicle_cols:
        if col not in sb_map or col not in tech_for_category:
            continue   # 跳过未定义映射的类别

        # 获取 mode, size.class, UCD_sector
        mode = sb_map[col]["mode"]
        size_class = sb_map[col]["size.class"]
        ucd_sector = mode_sector_map.get(mode, "")   # 使用 mode 映射，修复缺失问题

        # 计算该类别的全国总和
        total = nbs[col].sum()
        if total != 0:
            value_share = nbs.loc[nbs["province"] == prov, col].values[0] / total
        else:
            value_share = 0.0

        # 为该类别下每个技术生成一行
        for tech_name in tech_for_category[col]:
            if tech_name not in fuel_map:
                continue
            ucd_fuel, fuel_cat = fuel_map[tech_name]["UCD_fuel"], fuel_map[tech_name]["fuel"]
            rows.append({
                "province": prov,
                "UCD_sector": ucd_sector,
                "mode": mode,
                "size.class": size_class,
                "UCD_technology": tech_name,
                "UCD_fuel": ucd_fuel,
                "fuel": fuel_cat,
                "year": 2021,
                "value_share": value_share
            })

# 创建结果 DataFrame
result = pd.DataFrame(rows)

# 生成 GCAM 格式注释头
header = (
    "# File: provice_allocation.csv\n"
    "# Title: Custom provincial share for LDV_4W Car Liquids refined liquids in 2021\n"
    "# Units: Unitless (share)\n"
    "# Column types: cccccccnn\n"   # 7 个字符列 + 2 个数值列
    "# ----------\n"
)

# 写入 CSV（使用逗号分隔）
with open(output_path, "w", encoding="utf-8", newline="") as f:
    f.write(header)
    result.to_csv(f, index=False, sep=",", lineterminator="\n")

print(f"已生成: {output_path}")
print(result.head(20))   # 打印前几行预览