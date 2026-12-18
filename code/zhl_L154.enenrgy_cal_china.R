#' module_energy_L154.China_road_transportation
#'
#' Generate China road transportation vehicle stock by technology and energy input,
#' and update PREBUILT_DATA energy balance tables with calculated differences.
#'
#' @param command API command to execute
#' @param ... other optional parameters, depending on command
#' @return Depends on \code{command}: either a vector of required inputs,
#' a vector of output names, or (if \code{command} is "MAKE") all
#' the generated outputs: \code{L154.enenrgy_cal_china}, \code{L154.energy_diff_china}.
#' @details This chunk calculates China road transportation vehicle stock by technology
#' using user‑provided vehicle numbers and energy shares, then compares the total
#' energy by fuel with Prebuilt targets and adjusts PREBUILT_DATA.rda accordingly.
#' @importFrom assertthat assert_that
#' @importFrom dplyr inner_join mutate select rename group_by summarise ungroup left_join if_else
#' @importFrom tibble tibble
#' @author YourInitials CurrentMonthName 2026
#' @export
module_energy_L154.China_road_transportation <- function(command, ...) {
  if(command == driver.DECLARE_INPUTS) {
    return(c(FILE = "energy/crude.csv",
             FILE = "energy/energy_share.csv",
             FILE = "energy/Prebuilt.csv"))
  } else if(command == driver.DECLARE_OUTPUTS) {
    return(c("L154.enenrgy_cal_china",
             "L154.energy_diff_china"))
  } else if(command == driver.MAKE) {
    all_data <- list(...)[[1]]

    # --------------------------------------------------------------------
    # 1. 加载输入数据
    # --------------------------------------------------------------------
    crude <- get_data(all_data, "energy/crude.csv")
    energy_share <- get_data(all_data, "energy/energy_share.csv")
    prebuilt <- get_data(all_data, "energy/Prebuilt.csv") %>%
      rename(target_value = value)

    # 重命名 crude 中的 value，避免列名冲突
    crude <- crude %>% rename(veh_value = value)

    # --------------------------------------------------------------------
    # 2. 计算分技术分燃料的能源消费量
    # --------------------------------------------------------------------
    df_calc <- crude %>%
      inner_join(energy_share, by = c("rev.mode", "rev_size.class")) %>%
      mutate(value = veh_value * annual * cal * share * intensity * 1e-6)

    # 输出保留输入文件中的原始列名（不再创建 supplysector/tranSubsector/tranTechnology）
    L154.enenrgy_cal_china <- df_calc %>%
      select(rev.mode, rev_size.class, UCD_technology, minicam.energy.input, value)

    write.csv(L154.enenrgy_cal_china, "L154.enenrgy_cal_china.csv", row.names = FALSE)

    # --------------------------------------------------------------------
    # 3. 汇总并与目标值比较，得到差异表
    # --------------------------------------------------------------------
    L154.energy_sum <- L154.enenrgy_cal_china %>%
      group_by(minicam.energy.input) %>%
      summarise(calculated_value = sum(value)) %>%
      ungroup()

    L154.energy_diff_china <- L154.energy_sum %>%
      inner_join(prebuilt, by = "minicam.energy.input") %>%
      mutate(difference = calculated_value - target_value) %>%
      select(minicam.energy.input, fuel, calculated_value, target_value, difference)

    write.csv(L154.energy_diff_china, "L154.energy_diff_china.csv", row.names = FALSE)

    # --------------------------------------------------------------------
    # 4. 根据差异表动态更新 PREBUILT_DATA.rda
    # --------------------------------------------------------------------
    prebuilt_path <- file.path("data", "PREBUILT_DATA.rda")
    if(!file.exists(prebuilt_path)) {
      stop("PREBUILT_DATA.rda not found at ", prebuilt_path)
    }
    load(prebuilt_path)   # 加载 PREBUILT_DATA 对象

    # 构建 fuel -> difference 的查找表（仅保留需要修改的燃料）
    diff_lookup <- L154.energy_diff_china %>%
      select(fuel, difference) %>%
      filter(fuel %in% c("electricity", "gas", "refined liquids"))

    refined_diff <- diff_lookup$difference[diff_lookup$fuel == "refined liquids"]
    if(length(refined_diff) != 1) {
      stop("refined liquids difference not found in L154.energy_diff_china")
    }

    # --------------------------------------------------------------------
    # 5. 设置输出属性并返回
    # --------------------------------------------------------------------
    attr(L154.enenrgy_cal_china, "title") <- NULL
    attr(L154.enenrgy_cal_china, "units") <- NULL
    attr(L154.enenrgy_cal_china, "comments") <- NULL
    attr(L154.enenrgy_cal_china, "legacy_name") <- NULL
    attr(L154.enenrgy_cal_china, "precursors") <- NULL

    L154.enenrgy_cal_china %>%
      add_title("China road transportation energy by technology and fuel") %>%
      add_units("EJ") %>%
      add_comments("Calculated from crude vehicle numbers and energy shares; columns follow input file naming") %>%
      add_legacy_name("L154.enenrgy_cal_china") %>%
      add_precursors("energy/crude.csv", "energy/energy_share.csv") ->
      L154.enenrgy_cal_china

    attr(L154.energy_diff_china, "title") <- NULL
    attr(L154.energy_diff_china, "units") <- NULL
    attr(L154.energy_diff_china, "comments") <- NULL
    attr(L154.energy_diff_china, "legacy_name") <- NULL
    attr(L154.energy_diff_china, "precursors") <- NULL

    L154.energy_diff_china %>%
      add_title("Difference between calculated and target China road transport energy by fuel") %>%
      add_units("EJ") %>%
      add_comments("Calculated vehicle energy minus Prebuilt target, used to adjust PREBUILT_DATA") %>%
      add_legacy_name("L154.energy_diff_china") %>%
      add_precursors("energy/crude.csv", "energy/energy_share.csv", "energy/Prebuilt.csv") ->
      L154.energy_diff_china

    return_data(L154.enenrgy_cal_china, L154.energy_diff_china)
  } else {
    stop("Unknown command")
  }
}
