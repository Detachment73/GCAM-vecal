# update_prebuilt_data.R
# 该脚本应在 devtools::load_all() 之后、driver_drake() 之前运行

# 1. 加载基础数据 PREBUILT_DATA1.rda
prebuilt_path <- file.path("data", "PREBUILT_DATA1.rda")
if (!file.exists(prebuilt_path)) {
  stop("PREBUILT_DATA1.rda not found at ", prebuilt_path)
}
load(prebuilt_path)   # 加载 PREBUILT_DATA 对象到环境（假设文件中对象名为 PREBUILT_DATA）

# 2. 读取之前计算好的差异表（从 inst/extdata/energy 读取，并忽略注释行）
L154.energy_diff_china <- read.csv(
  file.path("inst", "extdata", "energy", "L154.energy_diff_china.csv"),
  stringsAsFactors = FALSE,
  comment.char = "#"
)

# 3. 构建燃料差异查找表
diff_lookup <- L154.energy_diff_china %>%
  dplyr::select(fuel, difference) %>%
  dplyr::filter(fuel %in% c("electricity", "gas", "refined liquids"))

refined_diff <- diff_lookup$difference[diff_lookup$fuel == "refined liquids"]
if (length(refined_diff) != 1) {
  stop("refined liquids difference not found in L154.energy_diff_china")
}

# 4. 更新 PREBUILT_DATA 中的几个表
# 4.1 L101.en_bal_EJ_R_Si_Fi_Yh_full
t1 <- PREBUILT_DATA[["L101.en_bal_EJ_R_Si_Fi_Yh_full"]]
cond1 <- (t1$GCAM_region_ID == 11 & t1$year == 2021 &
            t1$sector %in% c("in_trn_road", "TES", "out_resources") &
            t1$fuel %in% diff_lookup$fuel)
t1 <- t1 %>%
  dplyr::left_join(diff_lookup, by = "fuel") %>%
  dplyr::mutate(value = dplyr::if_else(cond1 & !is.na(difference), value + difference, value)) %>%
  dplyr::select(-difference)
PREBUILT_DATA[["L101.en_bal_EJ_R_Si_Fi_Yh_full"]] <- t1

# 4.2 L101.en_bal_EJ_ctry_Si_Fi_Yh_full
t2 <- PREBUILT_DATA[["L101.en_bal_EJ_ctry_Si_Fi_Yh_full"]]
cond2 <- (t2$iso == "chn" & t2$GCAM_region_ID == 11 & t2$year == 2021 &
            t2$sector %in% c("in_trn_road", "TES", "out_resources") &
            t2$fuel %in% diff_lookup$fuel)
t2 <- t2 %>%
  dplyr::left_join(diff_lookup, by = "fuel") %>%
  dplyr::mutate(value = dplyr::if_else(cond2 & !is.na(difference), value + difference, value)) %>%
  dplyr::select(-difference)
PREBUILT_DATA[["L101.en_bal_EJ_ctry_Si_Fi_Yh_full"]] <- t2

# 4.3 L101.in_EJ_ctry_trn_Fi_Yh
t3 <- PREBUILT_DATA[["L101.in_EJ_ctry_trn_Fi_Yh"]]
cond3 <- (t3$iso == "chn" & t3$sector == "in_trn_road" &
            t3$year == 2021 & t3$fuel %in% diff_lookup$fuel)
t3 <- t3 %>%
  dplyr::left_join(diff_lookup, by = "fuel") %>%
  dplyr::mutate(value = dplyr::if_else(cond3 & !is.na(difference), value + difference, value)) %>%
  dplyr::select(-difference)
PREBUILT_DATA[["L101.in_EJ_ctry_trn_Fi_Yh"]] <- t3

# 4.4 L121.in_EJ_R_TPES_crude_Yh
t4 <- PREBUILT_DATA[["L121.in_EJ_R_TPES_crude_Yh"]]
cond4 <- (t4$GCAM_region_ID == 11 & t4$sector == "TES" &
            t4$fuel == "crude oil" & t4$year == 2021)
t4 <- t4 %>%
  dplyr::mutate(value = dplyr::if_else(cond4, value + refined_diff, value))
PREBUILT_DATA[["L121.in_EJ_R_TPES_crude_Yh"]] <- t4

# 5. 保存更新后的数据到 PREBUILT_DATA.rda（覆盖原文件）
output_path <- file.path("data", "PREBUILT_DATA.rda")
save(PREBUILT_DATA, file = output_path, compress = "xz")
message("Updated PREBUILT_DATA saved to ", output_path,
        " (source: PREBUILT_DATA1.rda)")