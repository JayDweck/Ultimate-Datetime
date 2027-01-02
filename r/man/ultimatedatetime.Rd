\name{ultimatedatetime}
\docType{package}
\alias{ultimatedatetime-package}
\alias{ultimatedatetime}
\alias{utc_datetime}
\alias{utc_from_day_fraction}
\alias{utc_from_second_fraction}
\alias{local_datetime}
\alias{local_cal_coords}
\alias{date_coords}
\alias{date_from_day_of_year}
\alias{date_from_weekday_rule}
\alias{cal_coords}
\alias{tai_rel_datetime}
\alias{rel_from_seconds}
\alias{rel_from_days}
\alias{rel_cal_coords}
\alias{utc_offset}
\alias{uncertain}
\alias{time_zones}
\alias{as_utc}
\alias{utc_now}
\alias{local_now}
\alias{to_zone}
\alias{to_frame}
\alias{to_calendar}
\alias{to_gregorian}
\alias{to_julian}
\alias{as_cal_coords}
\alias{as_date_coords}
\alias{as_local_cal_coords}
\alias{as_local_datetime}
\alias{as_difftime}
\alias{utc_from_text}
\alias{local_from_text}
\alias{to_iso}
\alias{next_clock_change}
\alias{previous_clock_change}
\alias{rel_from_text}
\alias{rel_cal_from_text}
\alias{to_unix}
\alias{utc_from_unix}
\alias{to_julian_date}
\alias{utc_from_julian_date}
\alias{to_gps}
\alias{utc_from_gps}
\alias{round_to}
\alias{round_down}
\alias{round_up}
\alias{zone_abbreviation}
\alias{common_range}
\alias{probability_before}
\alias{library_version}
\alias{time_zone_version}
\alias{last_leap_second}
\alias{adjust}
\alias{utc_offset_of}
\alias{fields}
\alias{must_equal}
\alias{may_not_equal}
\alias{is_equal_midpoint}
\alias{is_not_equal_midpoint}
\alias{calendar_difference}
\alias{can_equal}
\alias{cannot_equal}
\alias{is_equal_range}
\alias{is_not_equal_range}
\alias{must_be_greater}
\alias{may_be_less_or_equal}
\alias{is_greater_midpoint}
\alias{is_less_or_equal_midpoint}
\alias{can_be_greater}
\alias{must_be_less_or_equal}
\alias{must_be_less}
\alias{may_be_greater_or_equal}
\alias{is_less_midpoint}
\alias{is_greater_or_equal_midpoint}
\alias{can_be_less}
\alias{must_be_greater_or_equal}
\title{Dates and Times with Uncertainty, Leap Seconds, Time Zones and Calendars}
\description{
  Represents any instant from the Big Bang to the year 100 billion, to a resolution of one attosecond.
  Chapter 16 of the manual, \url{https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md},
  describes this package, and the rest of the manual explains the ideas.
}
\section{Create values}{
  \code{utc_datetime}, \code{utc_from_day_fraction}, \code{utc_from_second_fraction}, \code{local_datetime},
  \code{tai_rel_datetime}, \code{rel_from_seconds}, \code{rel_from_days}, \code{rel_cal_coords}, \code{date_coords},
  \code{date_from_day_of_year}, \code{date_from_weekday_rule}, \code{cal_coords}, \code{local_cal_coords},
  \code{utc_offset}, \code{uncertain}, \code{utc_now} and \code{local_now}.

  \code{utc_from_text(text)} and \code{local_from_text(text, zone)} read text, such as \code{"2019-03-04 10:00 +/- 5 minutes"}.
  \code{zone} is for text that has no time zone. Write dates as 20190304 or 2019-03-04. Avoid 03/04/2019, which is
  4 March, as in the US, and 03.04.2019, which is 3 April, as in the UK.

  Dates and times take \code{year}, \code{month}, \code{day}, \code{hour}, \code{minute}, \code{second},
  \code{nanosecond} and \code{attosecond}, in that order, then these named arguments:
  \describe{
    \item{precision}{The unit the value is given in: \code{"exact"}, \code{"year"}, \code{"month"}, \code{"day"},
      \code{"hour"}, \code{"minute"}, \code{"second"}, \code{"millisecond"} and so on, or a number.}
    \item{uncertainty}{How many of those units it can be off by, either way. 0 means half of a unit.}
    \item{calendar}{\code{"gregorian"}, \code{"julian"}, \code{"swedish"}, \code{"britain"}, \code{"russia"},
      \code{"greece"}, or a country's last Julian date as a number, such as 17520902.}
    \item{zone}{For local times, a name such as \code{"America/New_York"}. See \code{time_zones()}.}
    \item{occurrence}{For local times that were repeated when the clocks went back, 1 or 2.}
    \item{frame}{For local times, \code{"wall"}, \code{"standard"} or \code{"universal"}.}
    \item{future_adjust}{What \code{adjust} keeps after the library is updated: \code{"time"} or \code{"instant"}.}
  }
}
\section{Convert and read them}{
  \code{to_zone}, \code{to_frame}, \code{to_calendar}, \code{to_julian}, \code{to_gregorian}, \code{as_utc},
  \code{as_cal_coords}, \code{as_date_coords}, \code{as_local_cal_coords}, \code{as_local_datetime},
  \code{as.POSIXct}, \code{as.Date}, \code{as_difftime}, \code{utc_offset_of} and \code{adjust}.
  \code{to_iso} gives ISO 8601 text, and \code{next_clock_change} and \code{previous_clock_change} give when the clocks change
  in the time zone, or \code{NA} if they do not.
  \code{zone_abbreviation} gives what the clocks are called, such as \code{"EST"}.

  \code{rel_from_text} reads lengths of time, such as \code{"3d 4h +/- 5 minutes"} or \code{"90 min"}, and \code{rel_cal_from_text} reads
  periods on the calendar, such as \code{"1 year 2 months"}. Without an uncertainty they are exact.

  \code{to_unix(x, unit)} and \code{utc_from_unix(value, unit)} convert to and from Unix time, whose unit is \code{"second"},
  \code{"millisecond"} or \code{"microsecond"}. \code{to_julian_date} and \code{utc_from_julian_date} do the same for Julian dates, and
  \code{to_gps} and \code{utc_from_gps} for the GPS week and the seconds of the week.

  \code{round_to(x, unit, count)}, \code{round_down} and \code{round_up} round to the start of a unit, such as \code{"hour"}, or of
  several, such as \code{round_to(x, "minute", 15)}.

  \code{common_range(...)} gives the earliest and latest times that are possible for all of the values, or \code{NA} if they do not agree.
  \code{probability_before(x, y)} is from 0 to 1. It assumes that every time in a range is equally likely, and that the errors of x and
  y are separate.
  \code{library_version()}, \code{time_zone_version()} and \code{last_leap_second()} are what the library has.
  Use \code{x$year} for one field, and \code{fields(x)} for all of them.
}
\section{Compare them}{
  \code{==} is the same value: the same instant and the same uncertainty. \code{<}, \code{<=}, \code{>} and
  \code{>=} mean "must be". These functions consider uncertainty in other ways: \code{must_equal}, \code{may_not_equal},
  \code{can_equal}, \code{cannot_equal}, \code{is_equal_midpoint}, \code{can_be_less}, \code{can_be_greater} and so on.
}
\examples{
meet <- local_datetime(2019, 7, 23, 10, zone = "America/New_York",
                       precision = "minute", uncertainty = 1)
to_zone(meet, "Asia/Kathmandu")
meet + rel_cal_coords(months = 1:3)
utc_datetime(2017, 1, 1) - utc_datetime(2016, 12, 31)
}
