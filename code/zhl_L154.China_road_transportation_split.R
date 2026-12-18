#' module_energy_L154.China_road_transportation_split
#'
#' Split China road transportation energy by detailed vehicle subtypes and combine with non-road transport.
#'
#' @param command API command to execute
#' @param ... other optional parameters, depending on command
#' @return Depends on \code{command}: either a vector of required inputs,
#' a vector of output names, or (if \code{command} is "MAKE") all
#' the generated outputs: \code{L154.enenrgy_cal_china_split}, \code{L154.transport_cal_china_split}.
#' @details This chunk takes the calculated China road transportation energy by
#' technology and fuel from \code{L154.enenrgy_cal_china} and splits selected
#' rev.mode/rev_size.class combinations into more detailed subtypes according to
#' shares in \code{energy/tbd1.csv}. It then combines road and non-road data,
#' adds UCD sector/category/technology/fuel information from \code{energy/tech.csv}
#' and \code{energy/fuel.csv}, and computes UCD_share as value / UCD_value.
#' @importFrom dplyr inner_join mutate select bind_rows arrange left_join group_by ungroup summarise distinct if_else rename
#' @importFrom assertthat assert_that
#' @author YourInitials CurrentMonthName 2026
#' @export
module_energy_L154.China_road_transportation_split <- function(command, ...) {
  if(command == driver.DECLARE_INPUTS) {
    return(c("L154.enenrgy_cal_china",
             FILE = "energy/tbd1.csv",
             FILE = "energy/alm_ej.csv",
             FILE = "energy/tech.csv",
             FILE = "energy/fuel.csv"))
  } else if(command == driver.DECLARE_OUTPUTS) {
    return(c("L154.enenrgy_cal_china_split",
             "L154.transport_cal_china_split"))
  } else if(command == driver.MAKE) {
    all_data <- list(...)[[1]]

    # --------------------------------------------------------------------
    # 1. 加载输入
    # --------------------------------------------------------------------
    road_raw <- get_data(all_data, "L154.enenrgy_cal_china")
    tbd_map <- get_data(all_data, "energy/tbd1.csv")
    non_road <- get_data(all_data, "energy/alm_ej.csv")
    tech_map <- get_data(all_data, "energy/tech.csv")
    fuel_map <- get_data(all_data, "energy/fuel.csv")

    # --------------------------------------------------------------------
    # 2. 道路数据拆分
    # --------------------------------------------------------------------
    split_rows <- road_raw %>%
      inner_join(tbd_map,
                 by = c("rev.mode", "rev_size.class", "UCD_technology", "minicam.energy.input")) %>%
      mutate(value = value * sub_share,
             rev_size.class = mode) %>%
      select(rev.mode, rev_size.class, UCD_technology, minicam.energy.input, value)

    non_split_rows <- road_raw %>%
      anti_join(tbd_map,
                by = c("rev.mode", "rev_size.class", "UCD_technology", "minicam.energy.input"))

    L154.enenrgy_cal_china_split <- bind_rows(non_split_rows, split_rows) %>%
      arrange(rev.mode, rev_size.class, UCD_technology, minicam.energy.input)

    write.csv(L154.enenrgy_cal_china_split, "L154.enenrgy_cal_china_split.csv", row.names = FALSE)

    for (att in c("title", "units", "comments", "legacy_name", "precursors")) {
      attr(L154.enenrgy_cal_china_split, att) <- NULL
    }

    L154.enenrgy_cal_china_split %>%
      add_title("China road transportation energy by detailed vehicle subtype") %>%
      add_units("EJ") %>%
      add_comments("Split from L154.enenrgy_cal_china using energy/tbd1.csv shares") %>%
      add_legacy_name("L154.enenrgy_cal_china_split") %>%
      add_precursors("L154.enenrgy_cal_china", "energy/tbd1.csv") ->
      L154.enenrgy_cal_china_split

    # --------------------------------------------------------------------
    # 3. 合并道路与非道路数据
    # --------------------------------------------------------------------
    # 道路数据添加 UCD_sector（Truck->Freight，其他->Passenger）
    road_with_sector <- L154.enenrgy_cal_china_split %>%
      mutate(UCD_sector = if_else(rev.mode == "Truck", "Freight", "Passenger"))

    # 非道路数据保留 UCD_sector
    non_road_clean <- non_road %>%
      select(UCD_sector, rev.mode, rev_size.class, UCD_technology, minicam.energy.input, value)

    combined <- bind_rows(road_with_sector, non_road_clean) %>%
      arrange(rev.mode, rev_size.class, UCD_technology, minicam.energy.input)

    # 重命名为 size.class 以便与 tech_map 匹配
    combined <- combined %>% rename(size.class = rev_size.class)

    # --------------------------------------------------------------------
    # 4. 添加完整的 tech 信息和燃料信息
    # --------------------------------------------------------------------
    tech_lookup <- tech_map %>%
      select(UCD_sector, rev.mode, size.class, iso, mode, UCD_category, rev_size.class, sce) %>%
      distinct()

    # 使用 UCD_sector + rev.mode + size.class 联合键确保唯一匹配
    combined <- combined %>%
      left_join(tech_lookup,
                by = c("UCD_sector" = "UCD_sector",
                       "rev.mode"    = "rev.mode",
                       "size.class"  = "size.class")) %>%
      left_join(fuel_map, by = "UCD_technology")

    # --------------------------------------------------------------------
    # 5. 计算 UCD_value 和 UCD_share
    # --------------------------------------------------------------------
    combined <- combined %>%
      group_by(UCD_category, minicam.energy.input) %>%
      mutate(UCD_value = sum(value)) %>%
      ungroup() %>%
      mutate(UCD_share = if_else(UCD_value == 0, 0, value / UCD_value))
    # 写出中间检查文件，包含 value 和 UCD_value
    write.csv(combined, "L154.transport_cal_china_split_check.csv", row.names = FALSE)

    # --------------------------------------------------------------------
    # 6. 输出最终表（先排序再选择列）
    # --------------------------------------------------------------------
    L154.transport_cal_china_split <- combined %>%
      arrange(rev.mode, rev_size.class, UCD_technology, minicam.energy.input) %>%
      select(iso, UCD_sector, mode, size.class, UCD_technology, UCD_fuel,
             UCD_category, fuel, UCD_share, rev.mode, rev_size.class, sce)

    write.csv(L154.transport_cal_china_split, "L154.transport_cal_china_split.csv", row.names = FALSE)

    for (att in c("title", "units", "comments", "legacy_name", "precursors")) {
      attr(L154.transport_cal_china_split, att) <- NULL
    }

    L154.transport_cal_china_split %>%
      add_title("China transportation energy by detailed vehicle subtype with UCD share") %>%
      add_units("EJ") %>%
      add_comments("Combined road and non-road transport energy, with UCD share computed as value / UCD_value (0 when UCD_value = 0)") %>%
      add_legacy_name("L154.transport_cal_china_split") %>%
      add_precursors("L154.enenrgy_cal_china", "energy/tbd1.csv", "energy/alm_ej.csv",
                     "energy/tech.csv", "energy/fuel.csv") ->
      L154.transport_cal_china_split

    return_data(L154.enenrgy_cal_china_split, L154.transport_cal_china_split)
  } else {
    stop("Unknown command")
  }
}
