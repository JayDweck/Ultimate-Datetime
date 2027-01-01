# The R demonstration.  It answers questions from the pages in the web folder, which it opens in a window.
#
#   Rscript demos/r_demo.R                      Show the window
#   Rscript demos/r_demo.R --port 8123 --serve  Only answer questions, for a test or another browser
#
# Or in R: source("demos/r_demo.R").  It needs the ultimatedatetime package, and nothing else.  The web server is the one
# that R uses for its help pages, which can only be reached from this computer.
suppressPackageStartupMessages(library(ultimatedatetime))

demonstration <- function(options) {
  this <- Find(Negate(is.null), lapply(sys.frames(), function(frame) frame$ofile))
  if (is.null(this)) this <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)[1L])
  this <- gsub("~+~", " ", this, fixed = TRUE)
  web <- file.path(dirname(normalizePath(this)), "web")

  # The answers ----------------------------------------------------------------------------------------------------
  # The arguments are the values from the page, as text

  tour_code <- c(
    'meet <- local_datetime(2019, 7, 23, 10, zone = "America/New_York", precision = "minute", uncertainty = 1)',
    'to_zone(meet, "Europe/London")',
    'to_zone(meet, "Asia/Kathmandu")',
    "as_utc(meet)",
    "lengths(unclass(meet))",
    'depart <- local_datetime(2019, 7, 23, 19, 30, zone = "America/New_York", precision = "minute", uncertainty = 5)',
    'arrive <- local_datetime(2019, 7, 24, 7, 35, zone = "Europe/London", precision = "minute", uncertainty = 5)',
    "arrive - depart",
    'noon <- local_datetime(2019, 11, 2, 12, zone = "America/New_York", precision = "minute", uncertainty = 1)',
    "noon + tai_rel_datetime(days = 1)",
    "noon + rel_cal_coords(days = 1)",
    'local_datetime(2019, 11, 3, 1, 30, zone = "America/New_York")',
    'first <- local_datetime(2019, 11, 3, 1, 30, zone = "America/New_York", occurrence = 1)',
    'second <- local_datetime(2019, 11, 3, 1, 30, zone = "America/New_York", occurrence = 2)',
    "second - first",
    'local_datetime(2019, 3, 10, 2, 30, zone = "America/New_York")',
    'to_zone(local_datetime(1870, 5, 15, 4, zone = "America/Chicago"), "America/New_York")',
    "cal_coords(2019, 1, 31) + rel_cal_coords(months = 1)",
    'cal_coords(2019, 1, 31) + rel_cal_coords(months = 1, end_of_month = "NDONM")',
    "cal_coords(2019, 7, 23) - cal_coords(1776, 7, 4)",
    'date_from_weekday_rule(2019, 11, 4, "thursday")',
    'holiday <- local_datetime(2019, 7, 4, zone = "America/New_York", precision = "day", uncertainty = 1)',
    'paris <- local_datetime(2019, 7, 4, 15, zone = "Europe/Paris", precision = "second", uncertainty = 1)',
    "can_equal(holiday, paris)",
    "must_equal(holiday, paris)",
    "holiday < paris",
    "can_be_less(holiday, paris)",
    "a <- uncertain(10, precision = 1, uncertainty = 2)",
    "b <- uncertain(8, precision = 1, uncertainty = 1)",
    "a + b",
    "a * b",
    'tai_rel_datetime(hours = 3, precision = "minute", uncertainty = 1) / tai_rel_datetime(hours = 2)',
    'utc_datetime(1582, 10, 4, 12, precision = "day") + rel_cal_coords(days = 1)',
    "utc_datetime(1582, 10, 5)",
    'cal_coords(1752, 9, 1, calendar = "britain") + rel_cal_coords(days = 2)',
    'to_gregorian(date_coords(1712, 2, 30, "swedish"))',
    'to_gregorian(date_coords(1917, 10, 25, "russia"))',
    "utc_datetime(2016, 12, 31, 23, 59, 60)",
    "utc_datetime(2017, 1, 1) - utc_datetime(2016, 12, 31, 23, 59, 59)",
    "utc_datetime(2016, 12, 31, 23, 58, 60)",
    "before <- utc_datetime(1964, 3, 31, 23, 59, 59)",
    "utc_datetime(1964, 4, 1) - before",
    "utc_datetime(-4539999999, precision = 12, uncertainty = 5)",
    "utc_datetime(99999999999, 12, 31, 23, 59, 59, 999999999, 999999999)",
    "tai_rel_datetime(attoseconds = 1)")

  # The dates and uncertainties of the oldest events are approximate
  event_code <- c(
    "utc_datetime(-13400000000, precision = 13, uncertainty = 2)",
    "utc_datetime(-4539999999, precision = 12, uncertainty = 5)",
    "utc_datetime(-574999999, precision = 12, uncertainty = 3)",
    'utc_datetime(-65999999, precision = "megayear", uncertainty = 1)',
    "utc_datetime(-299999, precision = 9, uncertainty = 3)",
    'utc_datetime(-9499, precision = "century", uncertainty = 5)',
    'utc_datetime(-2559, precision = "decade", uncertainty = 3)',
    'utc_datetime(1450, precision = "year", uncertainty = 5)',
    'utc_datetime(1903, 12, 17, 15, 35, precision = "minute", uncertainty = 1)',
    'utc_datetime(1969, 7, 20, 20, 17, 40, precision = "second", uncertainty = 1)',
    "utc_datetime(2016, 12, 31, 23, 59, 60)",
    'utc_datetime(2061, 7, 28, precision = "day", uncertainty = 1)',
    'utc_datetime(5000000000, precision = "gigayear", uncertainty = 1)',
    "utc_datetime(99999999999, 12, 31)")

  comparisons <- c("must_equal", "may_not_equal", "can_equal", "cannot_equal", "is_equal_midpoint", "is_not_equal_midpoint", "is_equal_range",
    "is_not_equal_range", "must_be_less", "must_be_greater", "can_be_less", "can_be_greater", "is_less_midpoint", "is_greater_midpoint",
    "must_be_less_or_equal", "must_be_greater_or_equal", "may_be_less_or_equal", "may_be_greater_or_equal", "is_less_or_equal_midpoint",
    "is_greater_or_equal_midpoint")

  run <- function(code, where) {
    tryCatch(list(result = format(eval(parse(text = code), where)), failed = FALSE),
             datetime_error = function(e) list(result = conditionMessage(e), failed = TRUE))
  }

  # The time from the page.  The attribute says whether it happened twice.
  read_local <- function(text) {
    parts <- strsplit(text, ",", fixed = TRUE)[[1L]]
    n <- as.numeric(parts[1:8])
    create <- function(occurrence) local_datetime(n[1], n[2], n[3], n[4], n[5], n[6], zone = parts[9], precision = n[7], uncertainty = n[8],
                                                  occurrence = occurrence)
    tryCatch(list(time = create(0), repeated = FALSE),
             repeated_time_error = function(e) list(time = create(as.numeric(parts[10])), repeated = TRUE))
  }

  # The TAI count as text, and as a difference in seconds
  tai_text <- function(t) sub("^0+(?=.)", "", sprintf("%.0f%09.0f%09.0f%09.0f", t$tai_gigaseconds, t$tai_seconds, t$tai_nanoseconds, t$tai_attoseconds), perl = TRUE)
  tai_difference <- function(b, a) (b$tai_gigaseconds - a$tai_gigaseconds) * 1e9 + (b$tai_seconds - a$tai_seconds) + (b$tai_nanoseconds - a$tai_nanoseconds) * 1e-9 +
    (b$tai_attoseconds - a$tai_attoseconds) * 1e-18

  answers <- list(
    ping = function() list(),
    info = function() list(language = "R", zones = I(time_zones())),
    tour = function() {
      where <- new.env()
      list(steps = lapply(tour_code, function(code) c(list(code = code), run(code, where))))
    },
    now = function(zone) tryCatch({
      t <- local_now(zone, "second", 1)
      list(time = list(t$year, t$month, t$day, t$hour, t$minute, t$second, 0, 1, t$zone, max(1, t$occurrence)))
    }, datetime_error = function(e) list(error = conditionMessage(e))),
    zones = function(a, zones) tryCatch({
      read <- read_local(a)
      time <- read$time
      # Any zone that does not exist is left out, and any time that would be before the Big Bang or after the last year
      cards <- lapply(Filter(nzchar, strsplit(zones, ",", fixed = TRUE)[[1L]]), function(zone) tryCatch({
        t <- to_zone(time, zone)
        list(zone = t$zone, hour = t$hour, minute = t$minute, second = t$second, date = format(as_date_coords(t)),
             day = (as_date_coords(t) > as_date_coords(time)) - (as_date_coords(t) < as_date_coords(time)),
             offset = utc_offset_of(t)$total_seconds, saving = t$daylight_saving_minutes)
      }, datetime_error = function(e) NULL))
      list(utc = format(as_utc(time)), repeated = read$repeated, cards = Filter(Negate(is.null), cards))
    }, datetime_error = function(e) list(error = conditionMessage(e), repeated = FALSE)),
    arithmetic = function(a, b, n, unit, `next`) {
      attempt <- function(expression) tryCatch(list(text = format(expression)), datetime_error = function(e) list(error = conditionMessage(e)))
      repeated <- c(a = FALSE, b = FALSE)
      start <- function() {
        read <- read_local(a)
        repeated[["a"]] <<- read$repeated
        read$time
      }
      end <- function() {
        read <- read_local(b)
        repeated[["b"]] <<- read$repeated
        read$time
      }
      n <- as.numeric(n)
      if (unit == "weeks") {
        n <- 7 * n
        unit <- "days"
      }
      amount <- structure(list(n), names = unit)
      list(exact = if (unit %in% c("months", "years")) list(error = "A month or a year has no exact length") else attempt(start() + do.call(tai_rel_datetime, amount)),
           period = attempt(start() + do.call(rel_cal_coords, c(amount, end_of_month = if (`next` == "1") "NDONM" else "LDOM"))),
           exactBetween = attempt(end() - start()),
           periodBetween = attempt(as_cal_coords(end()) - as_cal_coords(start())),
           repeatedA = repeated[["a"]], repeatedB = repeated[["b"]])
    },
    compare = function(a, b) tryCatch({
      a <- as_utc(read_local(a)$time)
      b <- as_utc(read_local(b)$time)
      list(a = list(text = format(a), size = a$uncertainty_seconds), b = list(text = format(b), size = b$uncertainty_seconds), difference = tai_difference(b, a),
           tests = lapply(comparisons, function(name) get(name)(a, b)), codes = I(paste0(comparisons, "(a, b)")))
    }, datetime_error = function(e) list(error = conditionMessage(e))),
    calendar = function(year, month, day, calendar) {
      dates <- Filter(Negate(is.null), lapply(1:31, function(i) tryCatch(
        date_coords(as.numeric(year), as.numeric(month), i, as.numeric(calendar)), datetime_error = function(e) NULL)))
      if (length(dates) == 0L) return(list(error = "This month is before the Big Bang or after the last year"))
      date <- c(Filter(function(d) d$day == as.numeric(day), dates), dates)[[1L]]
      list(days = lapply(dates, function(d) I(c(d$day, d$day_of_week))), day = date$day, text = format(date), weekday = date$day_of_week, dayOfYear = date$day_of_year,
           others = lapply(c(0, 1, 2, 17520902, 19180131, 19230215), function(other) tryCatch(format(to_calendar(date, other)), datetime_error = conditionMessage)))
    },
    leaps = function() {
      found <- lapply(1972:2029, function(year) lapply(list(c(6, 30), c(12, 31)), function(day) tryCatch({
        leap <- utc_datetime(year, day[1], day[2], 23, 59, 60)
        times <- leap - tai_rel_datetime(seconds = 3) + tai_rel_datetime(seconds = 0:8) # A vector of 9 times
        dates <- format(as_date_coords(as_cal_coords(times)))
        passed <- round((times - times[1])$total_seconds)
        list(date = format(as_date_coords(as_cal_coords(leap))), year = year, month = day[1],
             ticks = lapply(1:9, function(i) list(dates[i], times$hour[i], times$minute[i], times$second[i], passed[i])))
      }, datetime_error = function(e) NULL))) # An ordinary day
      list(leaps = Filter(Negate(is.null), unlist(found, recursive = FALSE)))
    },
    timeline = function() {
      today <- utc_now("second", 1)
      list(events = lapply(event_code, function(code) {
        t <- eval(parse(text = code))
        years <- tai_difference(t, today) / (365.2425 * 86400)
        list(code = code, text = format(t), years = years, distance = format(if (years < 0) today - t else t - today), tai = tai_text(t))
      }))
    })

  # The server and the window --------------------------------------------------------------------------------------

  # A list with names becomes an object, and one without becomes an array.  A vector marked with I() is always an array.
  json <- function(x) {
    if (is.list(x) || inherits(x, "AsIs")) {
      values <- vapply(unclass(x), json, "")
      if (is.null(names(x)) && length(x) > 0L) return(paste0("[", paste(values, collapse = ","), "]"))
      if (length(x) == 0L) return(if (is.null(names(x))) "[]" else "{}")
      return(paste0("{", paste0(vapply(names(x), json, ""), ":", values, collapse = ","), "}"))
    }
    if (is.character(x)) {
      x <- gsub('(["\\\\])', "\\\\\\1", enc2utf8(x))
      return(paste0('"', gsub("\n", "\\n", x, fixed = TRUE), '"'))
    }
    if (is.logical(x)) return(if (x) "true" else "false")
    format(unclass(x), digits = 15L, scientific = FALSE, trim = TRUE)
  }

  stop_at <- Inf
  files <- c("/" = "index.html", "/style.css" = "style.css", "/app.js" = "app.js", "/code.js" = "code.js", "/text.json" = "text.json")
  types <- c(html = "text/html", css = "text/css", js = "text/javascript", json = "application/json")
  handler <- function(path, query, body, headers) {
    path <- sub("^/custom/ultimate_datetime", "", path)
    if (path == "/api/quit") { # The page is closing.  Stop soon, unless there is another request, such as when it is reloaded.
      stop_at <<- proc.time()[["elapsed"]] + 3
      return(list(payload = "", "content-type" = "text/plain"))
    }
    stop_at <<- Inf
    if (path %in% names(files)) {
      file <- files[[path]]
      return(list(file = file.path(web, file), "content-type" = paste0(types[[tools::file_ext(file)]], "; charset=utf-8")))
    }
    start <- Sys.time()
    query <- query[nzchar(names(query))] # An address that ends with ? has one with no name
    answer <- tryCatch(do.call(answers[[sub("^/api/", "", path)]], as.list(query)), error = function(e) list(problem = conditionMessage(e)))
    answer$ms <- as.numeric(Sys.time() - start, units = "secs") * 1000
    list(payload = json(answer), "content-type" = "application/json; charset=utf-8", headers = "Cache-Control: no-store")
  }

  open_window <- function(address) {
    folders <- Sys.getenv(c("ProgramFiles(x86)", "ProgramFiles", "LocalAppData"))
    browsers <- c(file.path(folders, "Microsoft/Edge/Application/msedge.exe"), file.path(folders, "Google/Chrome/Application/chrome.exe"),
                  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge",
                  Sys.which(c("google-chrome", "chromium", "microsoft-edge")))
    browser <- browsers[nzchar(browsers) & file.exists(browsers)]
    if (length(browser) == 0L) return(utils::browseURL(address))
    start <- list(browser[1L], c(paste0("--app=", address), "--window-size=1240,840"), wait = FALSE, stdout = FALSE, stderr = FALSE)
    if (.Platform$OS.type == "windows") start$invisible <- FALSE # Otherwise R hides the window
    do.call(system2, start)
  }

  handlers <- get(".httpd.handlers.env", asNamespace("tools"))
  assign("ultimate_datetime", handler, envir = handlers)
  port <- match("--port", options)
  if (!is.na(port)) base::options(help.ports = as.integer(options[port + 1L]))
  port <- suppressMessages(tools::startDynamicHelp(NA))
  if (port <= 0L) stop("R could not start its web server")
  address <- sprintf("http://127.0.0.1:%d/custom/ultimate_datetime/", port)
  cat("The demonstration is at ", address, "\nIt stops when you close its window, or press Ctrl+C here.\n", sep = "")
  serve <- "--serve" %in% options
  if (!serve) open_window(address)
  while (serve || proc.time()[["elapsed"]] < stop_at) Sys.sleep(0.05) # R answers the page while it sleeps
  rm("ultimate_datetime", envir = handlers)
}

demonstration(commandArgs(TRUE))
