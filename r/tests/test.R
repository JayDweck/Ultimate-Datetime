library(ultimatedatetime)

failed <- 0L
passed <- 0L
check <- function(ok) {
  if (isTRUE(ok)) passed <<- passed + 1L
  else {
    failed <<- failed + 1L
    cat("FAILED:", deparse1(substitute(ok)), "\n")
  }
}
text <- function(x, expected) {
  if (identical(format(x), expected)) passed <<- passed + 1L
  else {
    failed <<- failed + 1L
    cat("FAILED:", format(x), "is not", expected, "\n")
  }
}
fails <- function(expression, class = "error", code = NULL) {
  e <- tryCatch({
    force(expression)
    NULL
  }, error = identity)
  if (inherits(e, class) && (is.null(code) || identical(as.integer(e$code), as.integer(code)))) passed <<- passed + 1L
  else {
    failed <<- failed + 1L
    cat("FAILED:", deparse1(substitute(expression)), "gave", if (is.null(e)) "no error" else c(class(e)[1L], conditionMessage(e)), "\n")
  }
}
new_york <- "America/New_York"

# UTC
t <- utc_datetime(2019, 7, 23, 10, 30, 15, 123456789, 987654321)
check(identical(unlist(fields(t)[1:8], use.names = FALSE), c(2019, 7, 23, 10, 30, 15, 123456789, 987654321)))
text(t, "23-Jul-2019 10:30:15.123456789 987654321 UTC")
years <- c(-13826151187, -4540000000, -1e9, -43, 0, 1, 1e9, 99999999999)
check(identical(utc_datetime(years)$year, years))
text(utc_datetime(-4539999999, precision = 12, uncertainty = 5), "4,540,000,000 BCE \u00b1 50 megayears UTC")
text(utc_datetime(2019, 7, 23, precision = "day"), "23-Jul-2019 UTC")
whole_day <- utc_datetime(2019, 7, 23, precision = "day")
check(identical(can_equal(whole_day, utc_datetime(2019, 7, 22:23, 15)), c(FALSE, TRUE)))
text(whole_day + tai_rel_datetime(hours = c(1, 24)), c("23-Jul-2019 13h \u00b1 12 hours UTC", "24-Jul-2019 UTC"))
text(calendar_difference(utc_datetime(2020, 3, 15, precision = "day", uncertainty = 2), utc_datetime(2019, 1, 10, precision = "day", uncertainty = 1)),
     "1 year 2 months 5 days \u00b1 3 days")
text(calendar_difference(local_datetime(2024, 3, 10, 12, zone = "America/New_York"), utc_datetime(2024, 3, 9, 17)), "23h")
# A day with 23 hours
spring <- local_datetime(2024, 3, 10, zone = "America/New_York", precision = "day")
midnight <- utc_datetime(2024, 3, 11, 4)
check(!can_equal(spring, midnight) && !can_equal(midnight, spring) && spring < midnight && midnight > spring)
check(identical(order(c(utc_datetime(2019, 7, 23, 13), whole_day, utc_datetime(2019, 7, 23, 11))), c(3L, 2L, 1L)))
check(utc_datetime(2019, precision = "second", uncertainty = -8)$uncertainty_seconds == 0.8)
text(utc_from_day_fraction(2019, 7, 23, 0.75, precision = "second"), "23-Jul-2019 18:00:00 UTC")
text(utc_from_second_fraction(2019, 7, 23, 10, 0, 15.25, precision = -2), "23-Jul-2019 10:00:15.25 UTC")
check(utc_datetime(2017) - utc_datetime(2016, 12, 31) == tai_rel_datetime(days = 1, seconds = 1))
check(utc_datetime(2016, 12, 31, 23, 59, 59) + tai_rel_datetime(seconds = 1) == utc_datetime(2016, 12, 31, 23, 59, 60))
check(utc_datetime(2019, 1, 31) + rel_cal_coords(months = 1) == utc_datetime(2019, 2, 28))
check((utc_datetime(2030, future_adjust = "instant") + tai_rel_datetime(1))$future_adjust == 2)
british <- utc_datetime(1752, 9, 2, calendar = "britain")
check(british$day == 13 && startsWith(format(british, calendar = 17520902), "02-Sep-1752"))
check(adjust(utc_datetime(2030)) == utc_datetime(2030))

# Errors
fails(utc_datetime(2019, 13), "datetime_error", 0x0008)
fails(utc_datetime(2019, 257), "datetime_error", 0x0008)
fails(utc_datetime(2019, -1), "datetime_error", 0x0008)
fails(utc_datetime(2019, 2, 29), "datetime_error", 0x0010)
fails(utc_datetime(2019, nanosecond = 5e9), "datetime_error", 0x0080)
fails(utc_datetime(2015, 12, 31, 23, 59, 60), "datetime_error", 0x0200)
fails(utc_datetime(2019, precision = 300), "datetime_error", 0x0400)
fails(utc_datetime(2019, calendar = 5), "datetime_error", 0x0020)
fails(utc_datetime(2019, precision = "fortnight"))
fails(utc_datetime(2019, 1.5))
fails(utc_datetime("2019"))
for (year in c(100000000001, 1e15, 1e300, -1e15, -13826151189)) fails(utc_datetime(year), "datetime_error")
for (zone in c("Nowhere", "", "S\u00e3o Paulo", strrep("x", 500))) fails(local_datetime(2019, zone = zone), "datetime_error", 0x1000)
fails(local_datetime(2019))
fails(utc_datetime(99999999999, 12, 31) + tai_rel_datetime(2), "date_range_error")
fails(utc_datetime(-13826151188, 12, 26) - tai_rel_datetime(2), "date_range_error")
fails(local_datetime(2019, 3, 10, 2, 30, zone = new_york), "skipped_time_error")
fails(local_datetime(2019, 11, 3, 1, 30, zone = new_york), "repeated_time_error")
fails(utc_datetime(2019) + 1)
fails(utc_datetime(2019) * utc_datetime(2019))
fails(utc_datetime(2019)$hours)
fails({ x <- utc_datetime(2019); x$year <- 2020 })
fails(utc_from_day_fraction(2019, 1, 1, Inf), "datetime_error")

# Vectors and missing values
months <- utc_datetime(2019, 1:12, 1)
check(length(months) == 12L && identical(months$month, as.numeric(1:12)))
check(identical(format(months[c(1, 12)]), c("01-Jan-2019 00:00:00.000000000 000000000 UTC", "01-Dec-2019 00:00:00.000000000 000000000 UTC")))
check(all(diff(as.numeric(as.POSIXct(months))) >= 28 * 86400))
check(identical((months + tai_rel_datetime(hours = 1:12))$hour, as.numeric(1:12)))
missing_ <- utc_datetime(c(2019, NA, 2021))
check(identical(is.na(missing_), c(FALSE, TRUE, FALSE)) && anyNA(missing_) && is.na(format(missing_)[2]) && is.na(missing_$year[2]))
check(identical(is.na(missing_ + tai_rel_datetime(1)), c(FALSE, TRUE, FALSE)) && identical(missing_ == missing_, c(TRUE, NA, TRUE)))
check(identical(is.na(to_zone(utc_datetime(2019), c("Asia/Tokyo", NA))), c(FALSE, TRUE)))
check(identical(to_zone(utc_datetime(2019), c("Asia/Tokyo", new_york))$hour, c(9, 19)))
check(length(utc_datetime(numeric())) == 0L && length(utc_datetime(numeric()) + tai_rel_datetime(1)) == 0L)
check(identical(format(sort(rev(months))), format(months)) && identical(order(rev(months)), 12:1))
check(min(months) == months[1] && max(months) == months[12] && length(range(months)) == 2L)
check(length(unique(c(months, months))) == 12L && months[3] %in% months && identical(match(months[5], months), 5L) && !(utc_datetime(2020) %in% months))
frame <- data.frame(id = 1:12, when = months)
check(identical(dim(frame), c(12L, 2L)) && inherits(frame$when, "utc_datetime") && nrow(frame[frame$when > utc_datetime(2019, 6, 15), ]) == 6L)
check(nrow(frame[order(frame$when, decreasing = TRUE), ]) == 12L && frame[order(frame$when, decreasing = TRUE), "id"][1] == 12L)
changed <- months
changed[2] <- utc_datetime(2000)
changed[3] <- NA
check(changed$year[2] == 2000 && is.na(changed[3]) && length(changed) == 12L)
fails(changed[1] <- tai_rel_datetime(1))
fails(utc_datetime(2019, 1:3, 1:2))
fails(months + tai_rel_datetime(1:5))
check(length(rep(months, 2)) == 24L && inherits(lapply(months, identity)[[1]], "utc_datetime") && is.na(months[13]))
check(identical(unserialize(serialize(months, NULL)), months))

# Comparisons
a <- utc_datetime(2019, 7, 23, 10, 0, precision = "minute", uncertainty = 5)
b <- utc_datetime(2019, 7, 23, 10, 8, precision = "minute", uncertainty = 5)
check(a == a && !(a != a) && !must_equal(a, a) && !(a < b) && can_be_less(a, b) && is_less_midpoint(a, b) && can_equal(a, b))
here <- local_datetime(2019, 7, 23, 10, zone = new_york, precision = "minute", uncertainty = 5)
there <- to_zone(here, "Asia/Tokyo")
check(here == there && here == as_utc(here) && as_utc(here) == there && here - as_utc(there) == tai_rel_datetime(precision = "minute", uncertainty = 10))
fails(can_equal(a, 5))
fails(a < 5)
grid <- expand.grid(m1 = 0:7, u1 = 0:2, m2 = 0:7, u2 = 0:2)
make <- function(m, u) utc_datetime(2019, 1, 1, 0, 0, m, precision = ifelse(u > 0, 0, 99), uncertainty = u)
expected <- with(grid, {
  low1 <- m1 - u1; high1 <- m1 + u1; low2 <- m2 - u2; high2 <- m2 + u2
  same <- m1 == m2 & u1 == u2
  overlap <- low1 <= high2 & low2 <= high1
  list(must_equal = same & u1 == 0, may_not_equal = !(same & u1 == 0), is_equal_midpoint = m1 == m2, is_not_equal_midpoint = m1 != m2,
       can_equal = overlap, cannot_equal = !overlap, is_equal_range = same, is_not_equal_range = !same,
       must_be_greater = low1 > high2, may_be_less_or_equal = low1 <= high2, is_greater_midpoint = m1 > m2, is_less_or_equal_midpoint = m1 <= m2,
       can_be_greater = high1 > low2, must_be_less_or_equal = high1 <= low2, must_be_less = high1 < low2, may_be_greater_or_equal = high1 >= low2,
       is_less_midpoint = m1 < m2, is_greater_or_equal_midpoint = m1 >= m2, can_be_less = low1 < high2, must_be_greater_or_equal = low1 >= high2)
})
x <- make(grid$m1, grid$u1)
y <- make(grid$m2, grid$u2)
for (name in names(expected)) check(identical(get(name)(x, y), expected[[name]]))
check(identical(list(x == y, x != y, x < y, x <= y, x > y, x >= y),
                unname(expected[c("is_equal_range", "is_not_equal_range", "must_be_less", "must_be_less_or_equal", "must_be_greater", "must_be_greater_or_equal")])))

# Local times
t <- local_datetime(2019, 7, 23, 10, zone = new_york, precision = "minute", uncertainty = 1)
text(to_zone(t, "Asia/Kathmandu"), "23-Jul-2019 19:45 \u00b1 1 minute Asia/Kathmandu")
check(to_frame(t, "standard")$hour == 9 && utc_offset_of(t) == tai_rel_datetime(hours = -4) && t$daylight_saving_minutes == 60)
check(t$zone == new_york && t$frame == 2 && t$occurrence == 0 && local_datetime(2019, zone = "US/Eastern")$zone == new_york)
both <- local_datetime(2019, 11, 3, 1, 30, zone = new_york, occurrence = 1:2)
check(both[2] - both[1] == tai_rel_datetime(hours = 1) && both[1] + tai_rel_datetime(hours = 1) == both[2] && identical(both$occurrence, c(1, 2)))
noon <- local_datetime(2019, 11, 2, 12, zone = new_york)
check((noon + tai_rel_datetime(1))$hour == 11 && (noon + rel_cal_coords(days = 1))$hour == 12 && (noon - rel_cal_coords(months = 1))$month == 10)
text(utc_offset_of(local_datetime(1850, 1, 1, 12, zone = new_york)), "-4h 56m 1.600000000 000000000s TAI")
text(as_date_coords(local_datetime(1917, 10, 25, zone = "Europe/Moscow", calendar = "russia")), "25-Oct-1917 Julian")
zones <- time_zones(older_names = TRUE)
check(length(time_zones()) >= 440L && all(local_datetime(2019, 7, 1, 12, zone = zones)$hour == 12))
lcc <- as_local_cal_coords(t)
check(lcc == to_zone(lcc, "Asia/Tokyo") && as_local_datetime(lcc) == local_datetime(2019, 7, 23, 10, zone = new_york) && lcc < lcc + tai_rel_datetime(hours = 1))
check(as_cal_coords(lcc + rel_cal_coords(months = 1))$month == 8 && as_utc(lcc)$hour == 14 && local_cal_coords(2019, 7, 23, 10, zone = new_york) == lcc)

# R's own dates and times
set.seed(1)
clock <- .POSIXct(floor(runif(5000, -1.2e10, 2.5e11)), tz = "UTC")
check(all(as.POSIXct(as_utc(clock)) == clock))
shown <- as.POSIXlt(clock)
check(all(as_utc(clock)$hour == shown$hour) && all(as_utc(clock)$year == shown$year + 1900))
recent <- .POSIXct(floor(runif(2000, 1.2e9, 1.58e9)), tz = "UTC")
for (zone in intersect(c(new_york, "Europe/London", "Asia/Tokyo", "Australia/Sydney"), OlsonNames())) {
  mine <- to_zone(as_utc(recent), zone)
  theirs <- as.POSIXlt(recent, tz = zone)
  check(all(mine$hour == theirs$hour & mine$minute == theirs$min & mine$day == theirs$mday))
}
days <- as.Date("1583-01-01") + sample(3e6, 5000)
check(all(as.Date(as_date_coords(days)) == days) && all(as_date_coords(days)$day_of_week == as.POSIXlt(days)$wday) &&
        all(as.Date(to_julian(as_date_coords(days))) == days))
check(abs((utc_now() - as_utc(Sys.time()))$total_seconds) < 5 && local_now("Asia/Tokyo")$zone == "Asia/Tokyo")
check(is.na(as_utc(as.POSIXct(NA))) && attr(as.POSIXct(t), "tzone") == new_york)
fails(as.POSIXct(utc_datetime(2016, 12, 31, 23, 59, 60)), "datetime_error")
fails(as.POSIXct(utc_datetime(1500)), "date_range_error")
fails(as_date_coords(as.Date("1500-01-01")), "date_range_error")

# Lengths from text, other counts of time, rounding, and uncertain times together
text(rel_from_text("3d 4h \u00b1 5 minutes"), "3d 4h 0m \u00b1 5 minutes TAI")
check(all(rel_from_text(c("90 min", "1.5 hours", "1:30", "PT1H30M", "1h 30m")) == tai_rel_datetime(minutes = 90)))
text(rel_cal_from_text("-P1Y2M3DT4H"), "-1 year 2 months 3 days 4h")
for (bad in c("", "5", "1 month", "4h 3d")) fails(rel_from_text(bad), "datetime_error", 0x0003)
fails(rel_cal_from_text("1 month 1 year"), "datetime_error", 0x0003)
fails(rel_from_text("99999999999999 days"), "date_range_error")
check(identical(is.na(rel_from_text(c("1h", NA))), c(FALSE, TRUE)))
t <- utc_datetime(2019, 7, 23, 14, 30, 15, 250000000)
check(to_unix(t) == 1563892215 && to_unix(t, "millisecond") == 1563892215250 && to_unix(to_zone(t, new_york)) == to_unix(t))
check(utc_from_unix(1563892215.25) == t && utc_from_unix(1563892215250, "millisecond") == t && utc_from_unix(to_unix(t, "microsecond"), "microsecond") == t)
check(to_unix(utc_from_unix(-1, "millisecond")) == -1 && utc_from_unix(-1, "millisecond")$nanosecond == 999000000)
check(all(as.numeric(as.POSIXct(utc_from_unix(c(0, 1e9, -1e9)))) == c(0, 1e9, -1e9)) && identical(is.na(to_unix(c(t, NA))), c(FALSE, TRUE)))
fails(to_unix(t, "day"))
fails(utc_from_unix(1e300), "date_range_error")
fails(utc_from_unix(-1e300), "date_range_error")
check(to_julian_date(utc_datetime(2000, hour = 12)) == 2451545 && utc_from_julian_date(2458687.9166666665) == utc_datetime(2019, 7, 23, 10))
check(utc_from_julian_date(2451545, 0.25) == utc_datetime(2000, hour = 18) && is.na(utc_from_julian_date(NA)))
fails(utc_from_julian_date(1e30), "date_range_error")
check(identical(to_gps(t), data.frame(week = 2063, seconds = 225033.25)) && utc_from_gps(2063, 225033.25) == t && utc_from_gps(0, 604800) == utc_from_gps(1))
local <- local_datetime(2019, 8, 16, 10, 7, 30, zone = new_york)
check(identical(to_iso(round_to(local, "minute", 15)), "2019-08-16T10:15:00-04:00") && to_iso(round_down(local, "day")) == "2019-08-16T00:00:00-04:00")
check(to_iso(round_up(local, "month", 3)) == "2019-10-01T00:00:00-04:00" && round_down(t, "year") == utc_datetime(2019))
fails(round_to(local, "minute", 7), "datetime_error", 0x0400)
fails(round_to(local, "minute", 1e9), "datetime_error", 0x0400)
check(identical(zone_abbreviation(local_datetime(2019, c(1, 7), zone = new_york)), c("EST", "EDT")) && is.na(zone_abbreviation(c(local, NA))[2]))
both <- utc_datetime(2019, 7, 23, 10, c(0, 15), precision = "minute", uncertainty = 10)
check(all(common_range(both) == utc_datetime(2019, 7, 23, 10, c(5, 10))) && identical(common_range(both[1], both[2]), common_range(both)))
check(all(is.na(common_range(both, utc_datetime(2020)))) && all(is.na(common_range(both, NA_utc <- both[1][NA]))))
check(identical(to_iso(common_range(to_zone(both[2], new_york), both[1])), c("2019-07-23T06:05:00-04:00", "2019-07-23T06:10:00-04:00")))
check(identical(probability_before(both, both[2]), c(0.96875, 0.5)) && probability_before(to_zone(both[2], new_york), both[1]) == 0.03125)
fails(common_range(5))

# Text, clock changes and versions
day <- utc_datetime(2019, 3, 4, precision = "day")
check(all(utc_from_text(c("20190304", "2019-03-04", "4 March 2019", "03/04/2019", "04.03.2019", format(day), to_iso(day))) == day))
check(utc_from_text("03.04.2019")$month == 4)
text(utc_from_text("2019-07-23T10:00-04:00 \u00b1 5 minutes"), "23-Jul-2019 14:00 \u00b1 5 minutes UTC")
t <- local_datetime(2018, 11, 4, 1, 30, zone = new_york, occurrence = 2, precision = "minute", uncertainty = -30)
check(local_from_text(format(t)) == t && to_iso(t) == "2018-11-04T01:30-05:00" && as_utc(local_from_text(to_iso(t), new_york))$hour == 6)
for (bad in c("", "03/04/19", "\u00e9", "2019-03-04 10:00 10:00")) fails(utc_from_text(bad), "datetime_error", 0x0003)
fails(local_from_text("20190304"), "datetime_error", 0x1000)
fails(utc_from_text("2019-02-30"), "datetime_error", 0x0010)
fails(utc_from_text(20190304))
fails(local_from_text("2018-11-04 01:30", new_york), "repeated_time_error")
fails(local_from_text("2019-03-10 02:30", new_york), "skipped_time_error")
check(identical(is.na(utc_from_text(c("20190304", NA))), c(FALSE, TRUE)) && is.na(utc_from_text(NA)) && is.na(to_iso(utc_from_text(NA))))
check(length(utc_from_text(character())) == 0L && length(local_from_text(character(), new_york)) == 0L)
check(identical(local_from_text("2019-03-04 10:00", c(new_york, "Asia/Tokyo"))$zone, c(new_york, "Asia/Tokyo")))
summer <- local_datetime(2026, 7, 4, zone = c(new_york, "Asia/Tokyo"))
check(identical(to_iso(next_clock_change(summer)), c("2026-11-01T01:00:00-05:00", NA)))
check(to_iso(previous_clock_change(summer))[1] == "2026-03-08T03:00:00-04:00" && is.na(previous_clock_change(local_datetime(1800, zone = "Asia/Tokyo"))))
check(grepl("^[0-9]+[.][0-9]+[.][0-9]+$", library_version()) && grepl("^[0-9]{4}[a-z]$", time_zone_version()) && last_leap_second() >= date_coords(2016, 12, 31))

# Calendars
d <- date_coords(1776, 7, 4)
text(to_julian(d), "23-Jun-1776 Julian")
check(d == to_julian(d) && d$day_of_week == 4 && d < date_coords(1776, 7, 5) && length(unique(c(d, to_julian(d)))) == 1L)
check(date_coords(2019, 7, 4)$day_of_year == 185 && date_from_day_of_year(2019, 185) == date_coords(2019, 7, 4))
check(date_from_weekday_rule(2019, 11, 4, "thursday") == date_coords(2019, 11, 28) && date_from_weekday_rule(2019, 5, "last", 1) == date_coords(2019, 5, 27))
fails(date_from_weekday_rule(2019, 11, 5, "monday"), "datetime_error")
fails(date_from_weekday_rule(2019, 3, "last", "tuesday", after = 27), "datetime_error")
fails(date_coords(1752, 9, 5, calendar = "britain"), "datetime_error")
fails(to_calendar(d, 7), "datetime_error")
fails(to_calendar(d, 19588218), "datetime_error", 0x0020)
fails(to_calendar(d, 19230229), "datetime_error", 0x0020)
fails(date_coords(1000000100, 2, 29), "datetime_error")
check(date_coords(2000001935, 7, 23) == to_calendar(date_coords(2000001935, 7, 23), "julian"))
text(utc_datetime(2019, 7, 23) + rel_cal_coords(months = 1, precision = 4, uncertainty = 1), "Aug-2019 \u00b1 1 month UTC")
text(date_coords(-43, 3, 15), "15-Mar-44 BCE")
jan31 <- cal_coords(2019, 1, 31)
check(jan31 + rel_cal_coords(months = 1) == cal_coords(2019, 2, 28) && jan31 + rel_cal_coords(months = 1, end_of_month = "NDONM") == cal_coords(2019, 3, 3))
fails(jan31 + rel_cal_coords(months = 1, end_of_month = "error"), "datetime_error")
fails(rel_cal_coords(end_of_month = 5), "datetime_error")
text(cal_coords(2019, 7, 23) - cal_coords(1776, 7, 4), "243 years 19 days")
text(cal_coords(1752, 9, 2, 9, calendar = "britain") + rel_cal_coords(days = 1), "14-Sep-1752 09:00:00.000000000 000000000")
text(rel_cal_coords(1, 14, hours = 30), "2 years 2 months 1 day 6h")
check(rel_cal_coords(-1, -2)$months == -2 && rel_cal_coords(seconds = 1e6, nanoseconds = 1e12) == rel_cal_coords(days = 11, hours = 14, minutes = 3, seconds = 20))
fails(rel_cal_coords(1, -1), "datetime_error")
est <- utc_offset(-5)
text(est + utc_offset(1, kind = "s-w"), "-04:00 u-w")
check(est$total_seconds == -18000 && cal_coords(2019, 7, 23, 2) + est == cal_coords(2019, 7, 22, 21))
fails(est + est, "datetime_error")

# Lengths of time and uncertain numbers
hour <- tai_rel_datetime(hours = 1)
text(-3 * hour, "-3h 0m 0.000000000 000000000s TAI")
text(3 * tai_rel_datetime(hours = 10, minutes = 30, precision = "minute", uncertainty = 2), "1d 7h 30m \u00b1 6 minutes TAI")
check(tai_rel_datetime(1, -1) == tai_rel_datetime(hours = 23) && abs(-hour) == hour && hour + hour - hour == hour && -hour < hour)
text(tai_rel_datetime(seconds = 1, attoseconds = -1), "0.999999999 999999999s TAI")
check((hour * 2.5)$total_seconds == 9000 && (hour / 2)$total_seconds == 1800 && (tai_rel_datetime(hours = 3) / tai_rel_datetime(hours = 2))$value == 1.5)
check(hour != tai_rel_datetime(hours = 1, precision = "second", uncertainty = 1) && as_difftime(hour) == as.difftime(1, units = "hours"))
check(identical(order(tai_rel_datetime(hours = c(2, -5, 0, -1))), c(2L, 4L, 3L, 1L)))
for (n in c(1e14, 1e18, 1e300)) fails(tai_rel_datetime(n), "date_range_error")
fails(tai_rel_datetime(4e13) * 2, "date_range_error")
check(rel_from_seconds(-2.5)$total_seconds == -2.5 && rel_from_days(1.5, precision = "minute") == tai_rel_datetime(1, 12, precision = "minute"))
u <- uncertain(10, 1, 2)
v <- uncertain(5, 0.1, 3)
text(c(u + v, u * v, u / v, 3 * u + 1, -u), paste(c("15", "50", "2.0", "31", "-10"), "\u00b1", c("2", "10", "0.5", "6", "2")))
check(ultimatedatetime:::raised("1.0 x 10^-01 +/- 2 x 10^-017", FALSE) == "1.0 x 10^-1 +/- 2 x 10^-17")
text(uncertain(0.1), "1.000 000 000 000 000 x 10\u207b\u00b9 \u00b1 2 x 10\u207b\u00b9\u2077")
check(uncertain(3) == 3 && uncertain(1.5)$value == 1.5 && u > 7 && can_equal(u, 12) && u != 10 && as.numeric(u) == 10)

cat(passed, "checks passed,", failed, "failed\n")
if (failed > 0L) quit(status = 1)
