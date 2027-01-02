# The classes.  A vector of values is a list of the bytes of C structures, with a class such as "utc_datetime".  Every
# class also has the class "ultimate_datetime", which has the methods that they share.

value <- function(x, class) structure(x, class = c(class, "ultimate_datetime"))
kind_of <- function(x) class(x)[1L]
instants <- c("utc_datetime", "local_datetime")

# Errors ----------------------------------------------------------------------------------------------------------

raise <- function(class, message, code = 0L, call = NULL) {
  stop(structure(class = c(class, "datetime_error", "error", "condition"),
                 list(message = message, call = call, code = code)))
}

# Return the values from a C function, or raise an error for the first one that is not valid.  text is what it read.
checked <- function(result, class, text = NULL) {
  codes <- result[[2L]]
  bad <- which(codes != 0L)
  if (length(bad) == 0L) return(value(result[[1L]], class))
  code <- codes[bad[1L]]
  kind <- switch(class, tai_rel_datetime = , rel_cal_coords = 1L, utc_offset = 2L, 0L)
  if (code == -2L) message <- "Invalid end of month convention"
  else if (!is.null(text) && code == 0x0003L && kind == 1L)
    message <- paste0(dQuote(text[bad[1L]], FALSE), " is not a length of time that can be read.  Use a form such as ",
                      if (class == "rel_cal_coords") "1 year 2 months, or 3 days 4h."
                      else "3d 4h +/- 5 minutes, or 90 min.  Months and years need rel_cal_from_text.")
  else if (!is.null(text) && code == 0x0003L)
    message <- paste0(dQuote(text[bad[1L]], FALSE), " is not a date and time that can be read.  Use a form such as 20190304, ",
                      "2019-03-04 10:00 or 4-Mar-2019 10:00 +/- 5 minutes.")
  else if (!is.null(text) && code == 0x8000L)
    message <- paste0("The clocks went back, so the local time in ", dQuote(text[bad[1L]], FALSE), " happened twice.  Add (-) for the first ",
                      "or (+) for the second, or the offset from UTC, such as -04:00.")
  else if (kind == 0L && code == 0x4000L) message <- "The clocks went forward and skipped this local time"
  else if (kind == 0L && code == 0x8000L)
    message <- "The clocks went back, so this local time happened twice.  Use occurrence = 1 for the first or occurrence = 2 for the second."
  else message <- sub("^FAILED ", "", trimws(.Call(C_describe, code, kind)))
  if (kind == 0L && bitwAnd(code, 0x0400L) != 0L)
    message <- paste0(message, ".  The largest uncertainty is 59 seconds, 59 minutes, 23 hours, 29 days or 11 months, ",
                      "and 9 of any other unit.  E.g., for 50 megayears, use a precision of 12, which is 10 megayears, and 5.")
  if (length(codes) > 1L) message <- paste0(message, " (element ", bad[1L], ")")
  error <- "datetime_error"
  if (kind == 0L) error <- switch(as.character(code), "16384" = "skipped_time_error", "32768" = "repeated_time_error",
                                  "1" = , "2" = "date_range_error", "datetime_error")
  if (kind == 1L && code == 1L) error <- "date_range_error"
  raise(error, message, code)
}

# Arguments -------------------------------------------------------------------------------------------------------

# Convert arguments to numeric vectors of the same length.  All except those in fractions must be whole numbers.
numbers <- function(..., fractions = character()) {
  args <- list(...)
  for (name in names(args)) {
    x <- args[[name]]
    if (is.logical(x) && all(is.na(x))) x <- as.numeric(x)
    if (!is.numeric(x)) stop("'", name, "' must be a number", call. = FALSE)
    x <- as.double(x)
    if (name %in% fractions) {
      if (any(is.infinite(x))) raise("datetime_error", paste0("'", name, "' must be finite"))
    } else if (any(x != trunc(x) | is.infinite(x), na.rm = TRUE))
      stop("'", name, "' must be a whole number", call. = FALSE)
    args[[name]] <- x
  }
  recycled(args)
}

# Repeat vectors to the length of the longest
recycled <- function(args) {
  n <- if (any(lengths(args) == 0L)) 0L else max(lengths(args))
  if (n > 0L && any(n %% lengths(args) != 0L)) stop("The lengths of the arguments do not match", call. = FALSE)
  lapply(unname(args), rep_len, n)
}

# Convert names to numbers.  Numbers are unchanged.
named <- function(x, names, what) {
  if (!is.character(x)) return(x)
  result <- names[tolower(x)]
  if (anyNA(result[!is.na(x)]))
    stop(what, " must be a number or one of: ", paste0('"', names(names), '"', collapse = ", "), call. = FALSE)
  unname(result)
}
precisions <- c(exact = 99, gigayear = 14, megayear = 11, millennium = 8, century = 7, decade = 6, year = 5, month = 4,
                day = 3, hour = 2, minute = 1, second = 0, millisecond = -3, microsecond = -6, nanosecond = -9,
                picosecond = -12, femtosecond = -15, attosecond = -18)
calendars <- c(gregorian = 0, julian = 1, swedish = 2, britain = 17520902, russia = 19180131, greece = 19230215)
frames <- c(universal = 0, standard = 1, wall = 2)
adjusts <- c(time = 1, instant = 2)
weekdays_ <- c(sunday = 0, monday = 1, tuesday = 2, wednesday = 3, thursday = 4, friday = 5, saturday = 6)
months_ends <- c(ldom = 0, ndonm = 1, error = 2)
as_precision <- function(x) named(x, precisions, "The precision")
as_calendar <- function(x) named(x, calendars, "The calendar")
as_frame <- function(x) named(x, frames, "The frame")
as_adjust <- function(x) named(x, adjusts, "future_adjust")

# As isValidCalendar in the C library: 0, 1, 2 or the last Julian date of a country
is_calendar <- function(calendar) {
  if (calendar %in% 0:2) return(TRUE)
  if (calendar < 15821004 || calendar > 41000228 || calendar != floor(calendar)) return(FALSE)
  month <- calendar %/% 100 %% 100
  day <- calendar %% 100
  if (month < 1 || month > 12) return(FALSE)
  days <- c(31, if (calendar %/% 10000 %% 4 == 0) 29 else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)
  day >= 1 && day <= days[month]
}

one_calendar <- function(calendar) {
  calendar <- as_calendar(calendar)
  if (length(calendar) != 1L || is.na(calendar) || !is_calendar(calendar))
    raise("datetime_error", "Invalid calendar", 0x0020L)
  as.integer(calendar)
}

# Constructors ----------------------------------------------------------------------------------------------------

utc_datetime <- function(year, month = 1, day = 1, hour = 0, minute = 0, second = 0, nanosecond = 0, attosecond = 0,
                         precision = "exact", uncertainty = 0, calendar = "gregorian", future_adjust = "time") {
  args <- numbers(year = year, month = month, day = day, hour = hour, minute = minute, second = second,
                  nanosecond = nanosecond, attosecond = attosecond, precision = as_precision(precision),
                  uncertainty = uncertainty, calendar = as_calendar(calendar), future_adjust = as_adjust(future_adjust))
  checked(.Call(C_newUtc, args), "utc_datetime")
}

utc_from_day_fraction <- function(year, month, day, fraction, precision = "exact", uncertainty = 0,
                                  calendar = "gregorian", future_adjust = "time") {
  args <- numbers(year = year, month = month, day = day, hour = -1, minute = 0, fraction = fraction,
                  precision = as_precision(precision), uncertainty = uncertainty, calendar = as_calendar(calendar),
                  future_adjust = as_adjust(future_adjust), fractions = "fraction")
  checked(.Call(C_newUtcFraction, args), "utc_datetime")
}

utc_from_second_fraction <- function(year, month, day, hour, minute, second, precision = "exact", uncertainty = 0,
                                     calendar = "gregorian", future_adjust = "time") {
  args <- numbers(year = year, month = month, day = day, hour = hour, minute = minute, second = second,
                  precision = as_precision(precision), uncertainty = uncertainty, calendar = as_calendar(calendar),
                  future_adjust = as_adjust(future_adjust), fractions = "second")
  if (any(args[[4L]] < 0, na.rm = TRUE)) raise("datetime_error", "The hour cannot be negative", 0x0040L)
  checked(.Call(C_newUtcFraction, args), "utc_datetime")
}

local_datetime <- function(year, month = 1, day = 1, hour = 0, minute = 0, second = 0, nanosecond = 0, attosecond = 0,
                           zone, occurrence = 0, precision = "exact", uncertainty = 0, calendar = "gregorian",
                           frame = "wall", future_adjust = "time") {
  zone <- as_zone(zone)
  args <- numbers(year = year, month = month, day = day, hour = hour, minute = minute, second = second,
                  nanosecond = nanosecond, attosecond = attosecond, precision = as_precision(precision),
                  uncertainty = uncertainty, calendar = as_calendar(calendar), future_adjust = as_adjust(future_adjust),
                  frame = as_frame(frame), occurrence = occurrence, zone = seq_along(zone))
  checked(.Call(C_newLocal, args[-15L], zone[args[[15L]]]), "local_datetime")
}

as_zone <- function(zone) {
  if (!is.character(zone) && !all(is.na(zone))) stop("The time zone must be text, such as \"America/New_York\"", call. = FALSE)
  zone <- as.character(zone)
  zone[!is.na(zone) & zone == ""] <- " " # Not a zone
  enc2utf8(zone)
}

local_cal_coords <- function(year, month = 1, day = 1, hour = 0, minute = 0, second = 0, nanosecond = 0, attosecond = 0,
                             zone, occurrence = 0, calendar = "gregorian", frame = "wall", future_adjust = "time") {
  coords <- cal_coords(year, month, day, hour, minute, second, nanosecond, attosecond, calendar)
  checked(.Call(C_calToLcc, coords, as_zone(zone), as.integer(c(as_frame(frame), occurrence, as_adjust(future_adjust)))),
          "local_cal_coords")
}

date_coords <- function(year, month, day, calendar = "gregorian") {
  checked(.Call(C_newDate, numbers(year = year, month = month, day = day, calendar = as_calendar(calendar))), "date_coords")
}

date_from_day_of_year <- function(year, day_of_year, calendar = "gregorian") {
  checked(.Call(C_newDateFromDay, numbers(year = year, day_of_year = day_of_year, calendar = as_calendar(calendar))),
          "date_coords")
}

date_from_weekday_rule <- function(year, month, week, weekday, after = 1, calendar = "gregorian") {
  if (is.character(week)) week <- named(week, c(last = 6), "The week")
  args <- numbers(year = year, month = month, week = week, weekday = named(weekday, weekdays_, "The weekday"), after = after,
                  calendar = as_calendar(calendar))
  checked(.Call(C_newDateFromRule, args), "date_coords")
}

cal_coords <- function(year, month, day, hour = 0, minute = 0, second = 0, nanosecond = 0, attosecond = 0,
                       calendar = "gregorian") {
  args <- numbers(year = year, month = month, day = day, hour = hour, minute = minute, second = second,
                  nanosecond = nanosecond, attosecond = attosecond, calendar = as_calendar(calendar))
  checked(.Call(C_newCal, args), "cal_coords")
}

tai_rel_datetime <- function(days = 0, hours = 0, minutes = 0, seconds = 0, nanoseconds = 0, attoseconds = 0,
                             precision = "exact", uncertainty = 0) {
  args <- numbers(days = days, hours = hours, minutes = minutes, seconds = seconds, nanoseconds = nanoseconds,
                  attoseconds = attoseconds, precision = as_precision(precision), uncertainty = uncertainty)
  checked(.Call(C_newRel, args), "tai_rel_datetime")
}

rel_from_seconds <- function(seconds, precision = "exact", uncertainty = 0) {
  args <- numbers(seconds = seconds, days = 0, precision = as_precision(precision), uncertainty = uncertainty,
                  fractions = "seconds")
  checked(.Call(C_newRelFraction, args), "tai_rel_datetime")
}

rel_from_days <- function(days, precision = "exact", uncertainty = 0) {
  args <- numbers(days = days, isdays = 1, precision = as_precision(precision), uncertainty = uncertainty, fractions = "days")
  checked(.Call(C_newRelFraction, args), "tai_rel_datetime")
}

rel_cal_coords <- function(years = 0, months = 0, days = 0, hours = 0, minutes = 0, seconds = 0, nanoseconds = 0,
                           attoseconds = 0, precision = "exact", uncertainty = 0, end_of_month = "LDOM") {
  args <- numbers(years = years, months = months, days = days, hours = hours, minutes = minutes, seconds = seconds,
                  nanoseconds = nanoseconds, attoseconds = attoseconds, precision = as_precision(precision),
                  uncertainty = uncertainty, end_of_month = named(end_of_month, months_ends, "end_of_month"))
  parts <- args[1:8]
  if (any(Reduce(`|`, lapply(parts, `<`, 0)) & Reduce(`|`, lapply(parts, `>`, 0)), na.rm = TRUE))
    raise("datetime_error", "The parts of a rel_cal_coords cannot have different signs")
  checked(.Call(C_newRelCal, args), "rel_cal_coords")
}

utc_offset <- function(hours = 0, minutes = 0, seconds = 0, hundredths = 0, kind = "u-s") {
  args <- numbers(hours = hours, minutes = minutes, seconds = seconds, hundredths = hundredths)
  if (any(Reduce(`|`, lapply(args, `<`, 0)) & Reduce(`|`, lapply(args, `>`, 0)), na.rm = TRUE))
    raise("datetime_error", "The parts of a utc_offset cannot have different signs")
  checked(.Call(C_newOffset, args, rep_len(as.character(kind), length(args[[1L]]))), "utc_offset")
}

uncertain <- function(value, precision = 0, uncertainty = 0) {
  if (inherits(value, "uncertain")) return(value)
  args <- numbers(value = value, precision = precision, uncertainty = uncertainty,
                  fractions = c("value", "precision", "uncertainty"))
  checked(.Call(C_newUncertain, args), "uncertain")
}

time_zones <- function(older_names = FALSE) sort(.Call(C_zones, isTRUE(older_names)), method = "radix")

# Conversions -----------------------------------------------------------------------------------------------------

needs <- function(x, classes) {
  if (!inherits(x, classes)) stop("This needs a ", paste(classes, collapse = " or "), ", not a ", kind_of(x), call. = FALSE)
}
unary <- function(f, x, class, ...) checked(.Call(f, x, as.integer(c(...))), class)

as_utc <- function(x, ...) UseMethod("as_utc")
as_utc.utc_datetime <- function(x, ...) x
as_utc.local_datetime <- function(x, ...) unary(C_localToUtc, x, "utc_datetime")
as_utc.local_cal_coords <- function(x, precision = "exact", uncertainty = 0, ...)
  unary(C_lccToUtc, x, "utc_datetime", as_precision(precision), uncertainty)
as_utc.cal_coords <- function(x, precision = "exact", uncertainty = 0, future_adjust = "time", ...)
  unary(C_calToUtc, x, "utc_datetime", as_precision(precision), uncertainty, as_adjust(future_adjust))
as_utc.POSIXct <- function(x, precision = "exact", uncertainty = 0, ...) {
  seconds <- as.numeric(x)
  seconds[!is.finite(seconds)] <- NA
  whole <- floor(seconds)
  t <- as.POSIXlt(.POSIXct(whole, tz = "UTC"))
  if (any(whole < -12219292800, na.rm = TRUE)) raise("date_range_error", posix_range)
  # A POSIXct is a number of seconds, which is accurate to about a microsecond
  utc_datetime(t$year + 1900, t$mon + 1, t$mday, t$hour, t$min, floor(t$sec), round((seconds - whole) * 1e6) %% 1e6 * 1000,
               precision = precision, uncertainty = uncertainty)
}
as_utc.POSIXlt <- function(x, ...) as_utc(as.POSIXct(x), ...)
posix_range <- "R's dates can only be converted on or after 15 October 1582, since they use the Gregorian calendar for all dates"

utc_now <- function(precision = "microsecond", uncertainty = 0) as_utc(Sys.time(), precision, uncertainty)
local_now <- function(zone, precision = "microsecond", uncertainty = 0) to_zone(utc_now(precision, uncertainty), zone)

to_zone <- function(x, zone, frame = NULL, calendar = "gregorian") {
  needs(x, c(instants, "local_cal_coords"))
  frame <- if (is.null(frame)) -1 else as_frame(frame)
  zone <- as_zone(zone)
  switch(kind_of(x),
         utc_datetime = checked(.Call(C_utcToZone, x, zone, as.integer(c(if (frame < 0) 2 else frame, one_calendar(calendar)))), "local_datetime"),
         local_datetime = checked(.Call(C_localToZone, x, zone, as.integer(frame)), "local_datetime"),
         local_cal_coords = checked(.Call(C_lccToZone, x, zone, as.integer(frame)), "local_cal_coords"))
}
to_frame <- function(x, frame) {
  needs(x, c("local_datetime", "local_cal_coords"))
  f <- if (inherits(x, "local_datetime")) C_localToZone else C_lccToZone
  checked(.Call(f, x, "", as.integer(as_frame(frame))), kind_of(x))
}

to_calendar <- function(x, calendar) {
  needs(x, c("date_coords", "cal_coords"))
  unary(if (inherits(x, "date_coords")) C_dateToCalendar else C_calToCalendar, x, kind_of(x), one_calendar(calendar))
}
to_gregorian <- function(x) to_calendar(x, "gregorian")
to_julian <- function(x) to_calendar(x, "julian")

as_cal_coords <- function(x) {
  needs(x, c(instants, "cal_coords", "local_cal_coords"))
  switch(kind_of(x), cal_coords = x, utc_datetime = unary(C_utcToCal, x, "cal_coords"),
         local_cal_coords = unary(C_lccToCal, x, "cal_coords"),
         local_datetime = unary(C_lccToCal, as_local_cal_coords(x), "cal_coords"))
}
as_date_coords <- function(x) {
  if (inherits(x, "date_coords")) return(x)
  if (inherits(x, "Date")) {
    t <- as.POSIXlt(x)
    if (any(as.numeric(x) < -141427, na.rm = TRUE)) raise("date_range_error", posix_range)
    return(date_coords(t$year + 1900, t$mon + 1, t$mday))
  }
  unary(C_calToDate, as_cal_coords(x), "date_coords")
}
as_local_cal_coords <- function(x) {
  needs(x, "local_datetime")
  unary(C_localToLcc, x, "local_cal_coords")
}
as_local_datetime <- function(x, precision = "exact", uncertainty = 0) {
  needs(x, "local_cal_coords")
  unary(C_lccToLocal, x, "local_datetime", as_precision(precision), uncertainty)
}

as.POSIXct.utc_datetime <- function(x, tz = "UTC", ...) {
  f <- fields(x)
  if (any(f$second == 60, na.rm = TRUE)) raise("datetime_error", "A POSIXct cannot represent a leap second")
  if (any(f$year < 1582 | (f$year == 1582 & (f$month < 10 | (f$month == 10 & f$day < 15))), na.rm = TRUE))
    raise("date_range_error", posix_range)
  .POSIXct(as.numeric(ISOdate(f$year, f$month, f$day, 0, tz = "UTC")) + (f$hour * 60 + f$minute) * 60 + f$second + f$nanosecond / 1e9, tz = tz)
}
as.POSIXct.local_datetime <- function(x, tz = NULL, ...) {
  if (is.null(tz)) {
    tz <- unique(stats::na.omit(x$zone))
    if (length(tz) != 1L) tz <- "UTC"
  }
  as.POSIXct(as_utc(x), tz = tz)
}
as.Date.date_coords <- function(x, ...) {
  f <- fields(to_gregorian(x))
  if (any(f$year < 1582 | (f$year == 1582 & (f$month < 10 | (f$month == 10 & f$day < 15))), na.rm = TRUE))
    raise("date_range_error", posix_range)
  as.Date(ISOdate(f$year, f$month, f$day, 12, tz = "UTC"))
}
as_difftime <- function(x) {
  needs(x, "tai_rel_datetime")
  as.difftime(x$total_seconds, units = "secs")
}

# Text in UTF-8.  A column of only NA is logical.
as_text <- function(x) {
  if (is.factor(x) || (is.logical(x) && all(is.na(x)))) x <- as.character(x)
  if (!is.character(x)) stop("'text' must be a character vector", call. = FALSE)
  enc2utf8(x)
}
utc_from_text <- function(text, future_adjust = "time") {
  args <- recycled(list(as_text(text), numbers(future_adjust = as_adjust(future_adjust))[[1L]]))
  checked(.Call(C_readUtc, args[2L], args[[1L]]), "utc_datetime", args[[1L]])
}
# zone is for text that has no time zone
local_from_text <- function(text, zone = "", future_adjust = "time") {
  args <- recycled(list(as_text(text), if (identical(zone, "")) zone else as_zone(zone), numbers(future_adjust = as_adjust(future_adjust))[[1L]]))
  checked(.Call(C_readLocal, args[3L], args[[1L]], args[[2L]]), "local_datetime", args[[1L]])
}
# Without an uncertainty, a length is exact
rel_from_text <- function(text) {
  text <- as_text(text)
  checked(.Call(C_readRel, text), "tai_rel_datetime", text)
}
rel_cal_from_text <- function(text) {
  text <- as_text(text)
  checked(.Call(C_readRelCal, text), "rel_cal_coords", text)
}

# Other counts of time.  A number in R has about 16 digits, which is not enough for nanoseconds since 1970.
unix_units <- c(second = 1, millisecond = 1e3, microsecond = 1e6)
unix_unit <- function(unit) {
  if (!is.character(unit) || length(unit) != 1L || !unit %in% names(unix_units))
    stop("The unit must be \"second\", \"millisecond\" or \"microsecond\"", call. = FALSE)
  unix_units[[unit]]
}
to_unix <- function(x, unit = "second") {
  needs(x, instants)
  units <- unix_unit(unit)
  counts <- .Call(C_utcCounts, as_utc(x))
  counts[[1L]] * units + counts[[2L]] %/% (1e9 / units)
}
utc_from_unix <- function(value, unit = "second", precision = "exact", uncertainty = 0, future_adjust = "time") {
  units <- unix_unit(unit)
  args <- numbers(value = value, rest = 0, precision = as_precision(precision), uncertainty = uncertainty,
                  future_adjust = as_adjust(future_adjust), fractions = "value")
  # A number such as 0.1 is not exact, so round it to the nearest microsecond
  whole <- floor(args[[1L]] / units)
  micro <- round((args[[1L]] - whole * units) * (1e6 / units))
  args[[1L]] <- whole + micro %/% 1e6
  args[[2L]] <- micro %% 1e6 * 1000
  checked(.Call(C_newUtcUnix, args), "utc_datetime")
}
to_julian_date <- function(x) {
  needs(x, instants)
  .Call(C_utcCounts, as_utc(x))[[3L]]
}
# A number has room for about 0.00004 seconds, so round it to the nearest millisecond, unless there is a fraction to add
utc_from_julian_date <- function(date, fraction = NULL, precision = "exact", uncertainty = 0, future_adjust = "time") {
  args <- numbers(date = date, fraction = if (is.null(fraction)) 0 else fraction, precision = as_precision(precision),
                  uncertainty = uncertainty, future_adjust = as_adjust(future_adjust), fractions = c("date", "fraction"))
  day <- floor(args[[1L]])
  rest <- args[[1L]] - day
  args[[2L]] <- if (is.null(fraction)) round(rest * 86400000) / 86400000 else args[[2L]] + rest
  args[[1L]] <- day
  checked(.Call(C_newUtcJulian, args), "utc_datetime")
}
to_gps <- function(x) {
  needs(x, instants)
  counts <- .Call(C_utcCounts, as_utc(x))
  data.frame(week = counts[[4L]], seconds = counts[[5L]])
}
utc_from_gps <- function(week, seconds = 0, precision = "exact", uncertainty = 0, future_adjust = "time") {
  args <- numbers(week = week, seconds = seconds, precision = as_precision(precision), uncertainty = uncertainty,
                  future_adjust = as_adjust(future_adjust), fractions = "seconds")
  checked(.Call(C_newUtcGps, args), "utc_datetime")
}

# Round to the start of a unit.  count is how many units, such as 15 for a quarter of an hour.
rounded <- function(x, unit, count, mode) {
  needs(x, instants)
  options <- numbers(unit = as_precision(unit), count = count, mode = mode)
  if (length(options[[1L]]) != 1L || anyNA(unlist(options))) stop("Give one unit and one count", call. = FALSE)
  unary(if (inherits(x, "utc_datetime")) C_utcRound else C_localRound, x, kind_of(x), pmax(pmin(unlist(options), 1000), -1000))
}
round_to <- function(x, unit, count = 1) rounded(x, unit, count, 0)
round_down <- function(x, unit, count = 1) rounded(x, unit, count, 1)
round_up <- function(x, unit, count = 1) rounded(x, unit, count, 2)

zone_abbreviation <- function(x) {
  needs(x, "local_datetime")
  .Call(C_localAbbreviation, x, 0L)
}
to_iso <- function(x) {
  needs(x, instants)
  .Call(if (inherits(x, "utc_datetime")) C_utcISO else C_localISO, x, 0L)
}
next_clock_change <- function(x) {
  needs(x, "local_datetime")
  unary(C_localNextChange, x, "local_datetime")
}
previous_clock_change <- function(x) {
  needs(x, "local_datetime")
  unary(C_localPreviousChange, x, "local_datetime")
}

# What the C library has.  Saved times may need adjust() after any of these changes.
library_version <- function() .Call(C_versions)[1L]
time_zone_version <- function() .Call(C_versions)[2L]
last_leap_second <- function() checked(.Call(C_leapSecond), "date_coords")

adjust <- function(x) {
  needs(x, instants)
  unary(if (inherits(x, "utc_datetime")) C_utcAdjust else C_localAdjust, x, kind_of(x))
}

utc_offset_of <- function(x) {
  needs(x, "local_datetime")
  unary(C_localUtcOffset, x, "tai_rel_datetime")
}

# Fields ----------------------------------------------------------------------------------------------------------

date_names <- c("year", "month", "day")
time_names <- c("hour", "minute", "second", "nanosecond", "attosecond")
uncertain_names <- c("precision", "uncertainty", "uncertainty_seconds")
tick_names <- c("tai_gigaseconds", "tai_seconds", "tai_nanoseconds", "tai_attoseconds")
field_names <- list(
  utc_datetime = c(date_names, time_names, uncertain_names, "future_adjust", tick_names),
  local_datetime = c(date_names, time_names, uncertain_names, "future_adjust", tick_names, "calendar", "frame", "occurrence",
                     "daylight_saving_minutes"),
  date_coords = c(date_names, "calendar", "day_of_week", "day_of_year"),
  cal_coords = c(date_names, time_names, "calendar"),
  local_cal_coords = c(date_names, time_names, "calendar", "frame"),
  tai_rel_datetime = c("total_seconds", uncertain_names, "is_negative", "gigaseconds", "seconds", "nanoseconds", "attoseconds"),
  rel_cal_coords = c("years", "months", "days", "hours", "minutes", "seconds", "nanoseconds", "attoseconds", "precision",
                     "uncertainty", "end_of_month"),
  utc_offset = c("total_seconds", "type"),
  uncertain = c("value", "precision", "uncertainty", "error"))

fields <- function(x) {
  f <- switch(kind_of(x), utc_datetime = C_utcFields, local_datetime = C_localFields, date_coords = C_dateFields,
              cal_coords = C_calFields, local_cal_coords = C_lccFields, tai_rel_datetime = C_relFields,
              rel_cal_coords = C_relCalFields, utc_offset = C_offsetFields, uncertain = C_uncertainFields,
              stop("This is not a value of Ultimate Datetime", call. = FALSE))
  result <- as.data.frame(stats::setNames(.Call(f, x), field_names[[kind_of(x)]]))
  if (inherits(x, "local_datetime")) result$zone <- .Call(C_localZone, x, 0L)
  if (inherits(x, "local_cal_coords")) result$zone <- .Call(C_lccZone, x, 0L)
  result
}

`$.ultimate_datetime` <- function(x, name) {
  f <- fields(x)
  if (!name %in% names(f)) stop("A ", kind_of(x), " has no field '", name, "'.  It has: ", paste(names(f), collapse = ", "), call. = FALSE)
  f[[name]]
}
`$<-.ultimate_datetime` <- function(x, name, value) stop("The fields cannot be changed.  Create a new value instead.", call. = FALSE)
.DollarNames.ultimate_datetime <- function(x, pattern = "") grep(pattern, names(fields(x[0L])), value = TRUE)

# Vectors ---------------------------------------------------------------------------------------------------------

`[.ultimate_datetime` <- function(x, i) {
  result <- unclass(x)[i]
  missing_ <- vapply(result, is.null, NA)
  result[missing_] <- list(raw())
  value(unname(result), kind_of(x))
}
`[[.ultimate_datetime` <- function(x, i) {
  if (length(i) != 1L) stop("Use [ ] for more than one value", call. = FALSE)
  value(list(unclass(x)[[i]]), kind_of(x))
}
same_kind <- function(x, other) {
  if (is.atomic(other) && all(is.na(other))) return(rep(list(raw()), length(other)))
  if (!identical(kind_of(x), kind_of(other)))
    stop("Cannot put a ", kind_of(other), " in a vector of ", kind_of(x), call. = FALSE)
  unclass(other)
}
`[<-.ultimate_datetime` <- function(x, i, value) {
  result <- unclass(x)
  result[i] <- same_kind(x, value)
  result[vapply(result, is.null, NA)] <- list(raw())
  structure(result, class = class(x))
}
`[[<-.ultimate_datetime` <- function(x, i, value) {
  x[i] <- value
  x
}
c.ultimate_datetime <- function(...) {
  args <- list(...)
  value(unlist(lapply(args, function(a) same_kind(args[[1L]], a)), recursive = FALSE), kind_of(args[[1L]]))
}
rep.ultimate_datetime <- function(x, ...) value(rep(unclass(x), ...), kind_of(x))
as.list.ultimate_datetime <- function(x, ...) lapply(seq_along(x), function(i) x[i])
is.na.ultimate_datetime <- function(x) lengths(unclass(x)) == 0L
`is.na<-.ultimate_datetime` <- function(x, value) {
  x[value] <- NA
  x
}
anyNA.ultimate_datetime <- function(x, recursive = FALSE) any(is.na(x))
as.data.frame.ultimate_datetime <- function(x, row.names = NULL, optional = FALSE, ..., nm = deparse1(substitute(x))) {
  result <- structure(list(x), class = "data.frame", row.names = if (is.null(row.names)) .set_row_names(length(x)) else row.names)
  if (!optional) names(result) <- nm
  result
}

# Text ------------------------------------------------------------------------------------------------------------

raised <- function(text, utf8 = isTRUE(l10n_info()[["UTF-8"]])) {
  # Use superscripts for powers of 10, and the plus or minus sign.  Without UTF-8, R would leave out the superscripts, so that
  # 10^-1 would look like 10.
  if (!utf8) return(gsub("\\^(-?)0*([0-9]+)", "^\\1\\2", text))
  # Few values have a power, and changing them is slow, so only change those
  powers <- grepl("^", text, fixed = TRUE)
  if (any(powers)) {
    changed <- text[powers]
    parts <- gregexpr("\\^-?[0-9]+", changed)
    regmatches(changed, parts) <- lapply(regmatches(changed, parts), function(p)
      chartr("-0123456789", "\u207b\u2070\u00b9\u00b2\u00b3\u2074\u2075\u2076\u2077\u2078\u2079", sub("^\\^(-?)0*([0-9]+)$", "\\1\\2", p)))
    text[powers] <- changed
  }
  gsub("+/-", "\u00b1", text, fixed = TRUE)
}
format.ultimate_datetime <- function(x, calendar = "gregorian", ...) {
  kind <- kind_of(x)
  f <- switch(kind, utc_datetime = C_utcText, local_datetime = C_localText, date_coords = C_dateText, cal_coords = C_calText,
              local_cal_coords = C_lccText, tai_rel_datetime = C_relText, rel_cal_coords = C_relCalText, utc_offset = C_offsetText,
              uncertain = C_uncertainText)
  text <- .Call(f, x, if (kind == "utc_datetime") one_calendar(calendar) else 0L)
  known <- !is.na(text)
  # Calendar values have no time zone, so remove the one that the C library adds
  if (kind %in% c("date_coords", "cal_coords")) text[known] <- sub(" (UTC|Universal)(?= |$)", "", text[known], perl = TRUE)
  if (kind == "date_coords") text[known] <- sub(" 00:00:00.000000000 000000000", "", text[known], fixed = TRUE)
  text[known] <- raised(text[known])
  text
}
as.character.ultimate_datetime <- function(x, ...) format(x, ...)
print.ultimate_datetime <- function(x, max = 100L, ...) {
  if (length(x) == 0L) cat("<", kind_of(x), " of length 0>\n", sep = "")
  else print(noquote(format(utils::head(x, max))), ...)
  if (length(x) > max) cat("... and", length(x) - max, "more\n")
  invisible(x)
}
head.ultimate_datetime <- function(x, n = 6L, ...) x[seq_len(if (n < 0L) max(length(x) + n, 0L) else min(n, length(x)))]
tail.ultimate_datetime <- function(x, n = 6L, ...) rev(utils::head(rev(x), n))
rev.ultimate_datetime <- function(x) x[rev(seq_along(x))]
summary.ultimate_datetime <- function(object, ...) {
  c(Length = as.character(length(object)), Class = kind_of(object), "NA's" = as.character(sum(is.na(object))))
}
str.ultimate_datetime <- function(object, ...) cat(" ", kind_of(object), "[1:", length(object), "] ", paste(format(utils::head(object, 3L)), collapse = ", "),
                                                   if (length(object) > 3L) " ...", "\n", sep = "")

# Same value ------------------------------------------------------------------------------------------------------

# Text that is the same for values that are ==, for unique, duplicated, match and %in%
key <- function(x) {
  kind <- kind_of(x)
  if (kind == "local_cal_coords") return(key(as_utc(x)))
  if (kind %in% c("date_coords", "cal_coords")) f <- fields(to_julian(x)) else f <- fields(x)
  columns <- switch(kind, utc_datetime = , local_datetime = c(tick_names, "uncertainty_seconds"),
                    tai_rel_datetime = c("is_negative", "gigaseconds", "seconds", "nanoseconds", "attoseconds", "uncertainty_seconds"),
                    date_coords = date_names, cal_coords = c(date_names, time_names), uncertain = c("value", "error"), names(f))
  result <- do.call(paste, c(lapply(f[columns], format, digits = 17, scientific = FALSE, trim = TRUE), sep = "/"))
  result[is.na(x)] <- NA
  result
}
mtfrm.ultimate_datetime <- function(x) key(x)
duplicated.ultimate_datetime <- function(x, incomparables = FALSE, ...) duplicated(key(x), ...)
unique.ultimate_datetime <- function(x, incomparables = FALSE, ...) x[!duplicated(x, ...)]

# Ranks by midpoint, for sort and order
xtfrm.ultimate_datetime <- function(x) {
  kind <- kind_of(x)
  if (kind == "local_cal_coords") return(xtfrm(as_utc(x)))
  f <- fields(x)
  columns <- switch(kind, utc_datetime = .Call(C_utcMidpoints, x), local_datetime = .Call(C_localMidpoints, x),
                    tai_rel_datetime = lapply(f[c("gigaseconds", "seconds", "nanoseconds", "attoseconds")], `*`, 1 - 2 * f$is_negative),
                    uncertain = f["value"], date_coords = fields(to_julian(x))[date_names],
                    cal_coords = fields(to_julian(x))[c(date_names, time_names)],
                    stop("A ", kind, " cannot be sorted", call. = FALSE))
  columns <- unname(as.list(columns))
  o <- do.call(order, columns)
  if (length(o) == 0L) return(integer())
  changed <- Reduce(`|`, lapply(columns, function(v) c(FALSE, v[o][-1L] != v[o][-length(o)])))
  rank <- integer(length(o))
  rank[o] <- cumsum(ifelse(is.na(changed), TRUE, changed))
  rank[is.na(x)] <- NA
  rank
}
Summary.ultimate_datetime <- function(..., na.rm = FALSE) {
  x <- c(...)
  if (!.Generic %in% c("min", "max", "range")) stop("'", .Generic, "' is not defined for a ", kind_of(x), call. = FALSE)
  if (na.rm) x <- x[!is.na(x)]
  if (length(x) == 0L) stop("There are no values", call. = FALSE)
  if (anyNA(x)) return(x[which(is.na(x))[1L]])
  o <- order(x)
  switch(.Generic, min = x[o[1L]], max = x[o[length(o)]], range = x[o[c(1L, length(o))]])
}

# Operators -------------------------------------------------------------------------------------------------------

as_uncertain_or_null <- function(x) if (inherits(x, "uncertain")) x else if (is.numeric(x) && !is.object(x)) uncertain(x) else NULL

binary <- function(f, x, y, class) checked(.Call(f, x, y), class)

Ops.ultimate_datetime <- function(e1, e2) {
  op <- .Generic
  wrong <- function() stop("'", op, "' is not defined for ", if (missing(e2)) kind_of(e1) else paste(kind_of(e1), "and", kind_of(e2)), call. = FALSE)
  if (missing(e2)) {
    if (op == "+") return(e1)
    if (op != "-") wrong()
    return(switch(kind_of(e1), tai_rel_datetime = unary(C_relNegate, e1, "tai_rel_datetime"), rel_cal_coords = unary(C_relCalNegate, e1, "rel_cal_coords"),
                  utc_offset = unary(C_offsetNegate, e1, "utc_offset"), uncertain = unary(C_uncertainNegate, e1, "uncertain"), wrong()))
  }
  if (op %in% c("==", "!=", "<", "<=", ">", ">=")) return(compare_values(e1, e2, op, wrong))
  a <- kind_of(e1)
  b <- kind_of(e2)
  numeric1 <- is.numeric(e1) && !is.object(e1)
  numeric2 <- is.numeric(e2) && !is.object(e2)

  # Uncertain numbers
  if ((a == "uncertain" || numeric1) && (b == "uncertain" || numeric2)) {
    f <- switch(op, "+" = C_uncertainPlus, "-" = C_uncertainMinus, "*" = C_uncertainTimes, "/" = C_uncertainOver, wrong())
    return(binary(f, uncertain(e1), uncertain(e2), "uncertain"))
  }
  # Lengths of time and numbers
  if (op == "*" && b == "tai_rel_datetime" && (a == "uncertain" || numeric1)) return(binary(C_relTimes, e2, uncertain(e1), b))
  if (a == "tai_rel_datetime" && (b == "uncertain" || numeric2)) {
    if (op == "*") return(binary(C_relTimes, e1, uncertain(e2), a))
    if (op == "/") return(binary(C_relTimes, e1, uncertain(1) / e2, a))
    wrong()
  }
  if (a == "tai_rel_datetime" && b == a)
    return(switch(op, "+" = binary(C_relPlusRel, e1, e2, a), "-" = binary(C_relMinusRel, e1, e2, a), "/" = binary(C_relOverRel, e1, e2, "uncertain"), wrong()))
  if (!op %in% c("+", "-")) wrong()
  # Put the date first
  lengths_ <- c("tai_rel_datetime", "rel_cal_coords", "utc_offset")
  if (op == "+" && a %in% lengths_ && !b %in% lengths_) return(e2 + e1)
  if (op == "-" && a %in% instants && b %in% instants) {
    if (a == "utc_datetime" && b == a) return(binary(C_utcMinusUtc, e1, e2, "tai_rel_datetime"))
    return(binary(C_localMinusLocal, as_local(e1), as_local(e2), "tai_rel_datetime"))
  }
  if (op == "-" && a == b) {
    if (a == "cal_coords") return(binary(C_calMinusCal, e1, e2, "rel_cal_coords"))
    if (a == "local_cal_coords") return(binary(C_lccMinusLcc, e1, e2, "tai_rel_datetime"))
  }
  f <- switch(paste(a, op, b),
              "utc_datetime + tai_rel_datetime" = C_utcPlusRel, "utc_datetime - tai_rel_datetime" = C_utcMinusRel,
              "utc_datetime + rel_cal_coords" = C_utcPlusRelCal, "utc_datetime - rel_cal_coords" = C_utcMinusRelCal,
              "local_datetime + tai_rel_datetime" = C_localPlusRel, "local_datetime - tai_rel_datetime" = C_localMinusRel,
              "local_datetime + rel_cal_coords" = C_localPlusRelCal, "local_datetime - rel_cal_coords" = C_localMinusRelCal,
              "local_cal_coords + tai_rel_datetime" = C_lccPlusRel, "local_cal_coords - tai_rel_datetime" = C_lccMinusRel,
              "local_cal_coords + rel_cal_coords" = C_lccPlusRelCal, "local_cal_coords - rel_cal_coords" = C_lccMinusRelCal,
              "cal_coords + rel_cal_coords" = C_calPlusRelCal, "cal_coords - rel_cal_coords" = C_calMinusRelCal,
              "cal_coords + utc_offset" = C_calPlusOffset, "utc_offset + utc_offset" = C_offsetPlusOffset,
              "utc_offset - utc_offset" = C_offsetMinusOffset, wrong())
  binary(f, e1, e2, a)
}

compare_values <- function(e1, e2, op, wrong) {
  if (kind_of(e1) %in% c(instants, "uncertain") || kind_of(e2) %in% c(instants, "uncertain"))
    return(compare(e1, e2, switch(op, "==" = "isEqualRange", "!=" = "isNotEqualRange", "<" = "mustBeLess", "<=" = "mustBeLessOrEqual",
                                  ">" = "mustBeGreater", ">=" = "mustBeGreaterOrEqual")))
  kind <- kind_of(e1)
  if (kind != kind_of(e2)) wrong()
  if (kind %in% c("rel_cal_coords", "utc_offset") || (kind == "tai_rel_datetime" && op %in% c("==", "!="))) {
    if (!op %in% c("==", "!=")) wrong()
    keys <- recycled(list(key(e1), key(e2)))
    return(if (op == "==") keys[[1L]] == keys[[2L]] else keys[[1L]] != keys[[2L]])
  }
  order_ <- .Call(switch(kind, tai_rel_datetime = C_relOrder, date_coords = C_dateOrder, cal_coords = C_calOrder, local_cal_coords = C_lccOrder), e1, e2)
  get(op, baseenv())(order_, 0L)
}

Math.ultimate_datetime <- function(x, ...) {
  if (.Generic != "abs" || !kind_of(x) %in% c("tai_rel_datetime", "uncertain"))
    stop("'", .Generic, "' is not defined for a ", kind_of(x), call. = FALSE)
  negative <- which(if (inherits(x, "uncertain")) x$value < 0 else x$is_negative == 1)
  if (length(negative)) x[negative] <- -x[negative]
  x
}
as.double.uncertain <- function(x, ...) x$value

# x - y as a period on the calendar, such as 1 year, 2 months and 5 days.  The uncertainties are added.  With local times, both
# are on the clock and the calendar of y.
calendar_difference <- function(x, y) {
  needs(x, instants)
  needs(y, instants)
  if (inherits(x, "utc_datetime") && inherits(y, "utc_datetime")) return(checked(.Call(C_utcCalendarDifference, x, y), "rel_cal_coords"))
  checked(.Call(C_localCalendarDifference, as_local(x), as_local(y)), "rel_cal_coords")
}

# The comparisons that consider uncertainty -----------------------------------------------------------------------

# A local time must not be converted to UTC to compare it.  E.g., a whole day with 23 hours would become 24 hours.  Instead,
# put a UTC time in a zone that is the same as UTC.
as_local <- function(x) if (inherits(x, "local_datetime")) x else to_zone(x, "Etc/UTC")

# The earliest and latest times that are possible for all of the values, or NA if they do not agree
common_range <- function(...) {
  times <- list(...)
  if (length(times) == 0L || !all(vapply(times, inherits, TRUE, instants))) stop("common_range needs utc_datetime or local_datetime values", call. = FALSE)
  if (all(vapply(times, inherits, TRUE, "utc_datetime"))) return(value(.Call(C_utcCommon, do.call(c, times)), "utc_datetime"))
  both <- value(.Call(C_localCommon, do.call(c, lapply(times, as_local))), "local_datetime")
  if (inherits(times[[1L]], "utc_datetime")) as_utc(both) else both
}
# The probability that x is before y.  Every time in a range is equally likely, and the errors are separate.
probability_before <- function(x, y) {
  needs(x, instants)
  needs(y, instants)
  if (!inherits(x, "utc_datetime") || !inherits(y, "utc_datetime")) {
    x <- as_local(x)
    y <- as_local(y)
  }
  .Call(C_probability, x, y)
}
compare <- function(x, y, name) {
  if (inherits(x, "utc_datetime") && inherits(y, "utc_datetime")) return(.Call(C_compare, x, y, name))
  if (inherits(x, instants) && inherits(y, instants)) return(.Call(C_compare, as_local(x), as_local(y), name))
  a <- as_uncertain_or_null(x)
  b <- as_uncertain_or_null(y)
  if (is.null(a) || is.null(b)) stop("Cannot compare a ", kind_of(x), " with a ", kind_of(y), call. = FALSE)
  .Call(C_compare, a, b, name)
}
must_equal <- function(x, y) compare(x, y, "mustEqual")
may_not_equal <- function(x, y) compare(x, y, "mayNotEqual")
is_equal_midpoint <- function(x, y) compare(x, y, "isEqualMidpoint")
is_not_equal_midpoint <- function(x, y) compare(x, y, "isNotEqualMidpoint")
can_equal <- function(x, y) compare(x, y, "canEqual")
cannot_equal <- function(x, y) compare(x, y, "cannotEqual")
is_equal_range <- function(x, y) compare(x, y, "isEqualRange")
is_not_equal_range <- function(x, y) compare(x, y, "isNotEqualRange")
must_be_greater <- function(x, y) compare(x, y, "mustBeGreater")
may_be_less_or_equal <- function(x, y) compare(x, y, "mayBeLessOrEqual")
is_greater_midpoint <- function(x, y) compare(x, y, "isGreaterMidpoint")
is_less_or_equal_midpoint <- function(x, y) compare(x, y, "isLessOrEqualMidpoint")
can_be_greater <- function(x, y) compare(x, y, "canBeGreater")
must_be_less_or_equal <- function(x, y) compare(x, y, "mustBeLessOrEqual")
must_be_less <- function(x, y) compare(x, y, "mustBeLess")
may_be_greater_or_equal <- function(x, y) compare(x, y, "mayBeGreaterOrEqual")
is_less_midpoint <- function(x, y) compare(x, y, "isLessMidpoint")
is_greater_or_equal_midpoint <- function(x, y) compare(x, y, "isGreaterOrEqualMidpoint")
can_be_less <- function(x, y) compare(x, y, "canBeLess")
must_be_greater_or_equal <- function(x, y) compare(x, y, "mustBeGreaterOrEqual")
