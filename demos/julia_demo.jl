# The Julia demonstration.  It answers questions from the pages in the web folder, which it opens in a window.
#
#   julia demos/julia_demo.jl                      Show the window
#   julia demos/julia_demo.jl --port 8123 --serve  Only answer questions, for a test or another browser
#
# It uses the package in the julia folder of the project, and nothing else.
using Sockets

pushfirst!(LOAD_PATH, joinpath(@__DIR__, "..", "julia"))
using UltimateDatetime
import Dates

# The answers --------------------------------------------------------------------------------------------------------
# The arguments are the values from the page, as text

const TOUR = split(raw"""
meet = LocalDatetime(7, 23, 2019, "America/New_York"; h=10, p=1, u=1)
translate(meet, tz="Europe/London")
translate(meet, tz="Asia/Kathmandu")
UTCDatetime(meet)
sizeof(meet)
depart = LocalDatetime(7, 23, 2019, "America/New_York"; h=19, min=30, p=1, u=5)
arrive = LocalDatetime(7, 24, 2019, "Europe/London"; h=7, min=35, p=1, u=5)
arrive - depart
noon = LocalDatetime(11, 2, 2019, "America/New_York"; h=12, p=1, u=1)
noon + TAIRelDatetime(d=1)
noon + RelCalCoords(d=1)
LocalDatetime(11, 3, 2019, "America/New_York"; h=1, min=30)
first130 = LocalDatetime(11, 3, 2019, "America/New_York"; h=1, min=30, ba=1)
second130 = LocalDatetime(11, 3, 2019, "America/New_York"; h=1, min=30, ba=2)
second130 - first130
LocalDatetime(3, 10, 2019, "America/New_York"; h=2, min=30)
translate(LocalDatetime(5, 15, 1870, "America/Chicago"; h=4), tz="America/New_York")
CalCoords(1, 31, 2019) + RelCalCoords(m=1)
CalCoords(1, 31, 2019) + RelCalCoords(m=1, eom=NDONM)
CalCoords(7, 23, 2019) - CalCoords(7, 4, 1776)
DateCoords(2019, 11, 4, 4)
holiday = LocalDatetime(7, 4, 2019, "America/New_York"; p=3, u=1)
paris = LocalDatetime(7, 4, 2019, "Europe/Paris"; h=15, p=0, u=1)
holiday ==″ paris
holiday == paris
holiday < paris
holiday <″ paris
a = UncertainFloat64(10, p=1, u=2)
b = UncertainFloat64(8, p=1, u=1)
a + b
a * b
TAIRelDatetime(h=3, p=1, u=1) / TAIRelDatetime(h=2)
UTCDatetime(y=1582, m=10, d=4, h=12, p=3) + RelCalCoords(d=1)
UTCDatetime(y=1582, m=10, d=5)
CalCoords(9, 1, 1752, cal=17520902) + RelCalCoords(d=2)
asGregorian(DateCoords(2, 30, 1712, cal=2))
asGregorian(DateCoords(10, 25, 1917, cal=19180131))
UTCDatetime(y=2016, m=12, d=31, h=23, min=59, s=60)
UTCDatetime(y=2017, m=1, d=1) - UTCDatetime(y=2016, m=12, d=31, h=23, min=59, s=59)
UTCDatetime(y=2016, m=12, d=31, h=23, min=58, s=60)
before = UTCDatetime(y=1964, m=3, d=31, h=23, min=59, s=59)
UTCDatetime(y=1964, m=4, d=1) - before
UTCDatetime(gy=-4, y=-539999999, p=12, u=5)
UTCDatetime(gy=99, y=999999999, m=12, d=31, h=23, min=59, s=59, ns=999999999, as=999999999)
TAIRelDatetime(as=1)
""", '\n', keepempty=false)

# The dates and uncertainties of the oldest events are approximate
const EVENTS = split("""
UTCDatetime(gy=-13, y=-400000000, p=13, u=2)
UTCDatetime(gy=-4, y=-539999999, p=12, u=5)
UTCDatetime(y=-574999999, p=12, u=3)
UTCDatetime(y=-65999999, p=11, u=1)
UTCDatetime(y=-299999, p=9, u=3)
UTCDatetime(y=-9499, p=7, u=5)
UTCDatetime(y=-2559, p=6, u=3)
UTCDatetime(y=1450, p=5, u=5)
UTCDatetime(y=1903, m=12, d=17, h=15, min=35, p=1, u=1)
UTCDatetime(y=1969, m=7, d=20, h=20, min=17, s=40, p=0, u=1)
UTCDatetime(y=2016, m=12, d=31, h=23, min=59, s=60)
UTCDatetime(y=2061, m=7, d=28, p=3, u=1)
UTCDatetime(gy=5, p=14, u=1)
UTCDatetime(gy=99, y=999999999, m=12, d=31)
""", '\n', keepempty=false)

const COMPARISONS = ["==" => ==, "!=" => !=, "==″" => ==″, "!=″" => !=″, "==′" => ==′, "!=′" => !=′, "==‴" => ==‴, "!=‴" => !=‴,
    "<" => <, ">" => >, "<″" => <″, ">″" => >″, "<′" => <′, ">′" => >′, "<=" => <=, ">=" => >=, "<=″" => <=″, ">=″" => >=″, "<=′" => <=′, ">=′" => >=′]

text(x) = string(x)

whole(value) = parse(Int, value)

# The time from the page, and whether it happened twice
function read_local(value)
    parts = split(value, ',')
    y, m, d, h, min, s, p, u = whole.(parts[1:8])
    create(ba) = LocalDatetime(m, d, y, parts[9]; h=h, min=min, s=s, p=p, u=u, ba=ba)
    try
        return create(0), false
    catch problem
        problem isa RepeatedTimeError || rethrow()
        return create(whole(parts[10])), true
    end
end

order(a, b) = Int(a > b) - Int(a < b)
weekday(date) = Dates.dayofweek(date) % 7 # Sunday is 0 on the page
# The difference in seconds, without a correction for the times when UTC was set back
difference(b, a) = Float64(Int128(b.tai.seconds) - a.tai.seconds) + (Float64(b.tai.attoseconds) - Float64(a.tai.attoseconds)) * 1e-18

ping() = Dict()

function info()
    names = String[]
    for zone in 0:599
        name = unsafe_string(ccall((:getTimeZoneName, UltimateDatetime.LocPath), Cstring, (UInt32, UInt32), zone, 0))
        name == "" && break
        push!(names, name)
    end
    return Dict("language" => "Julia", "zones" => sort(names))
end

# The text of an answer, or the reason that there is none
function attempt(f)
    try
        return Dict("text" => text(f()))
    catch problem
        problem isa DatetimeError || rethrow()
        return Dict("error" => problem.message)
    end
end

function tour()
    place = Module()
    Core.eval(place, :(using UltimateDatetime))
    return Dict("steps" => map(TOUR) do code
        answer = attempt(() -> Base.invokelatest(identity, Core.eval(place, Meta.parse(code))))
        Dict("code" => code, "result" => something(get(answer, "text", nothing), get(answer, "error", nothing)), "failed" => haskey(answer, "error"))
    end)
end

function now(; zone)
    t = Dates.now(LocalDatetime, zone; precision=:second, uncertainty=1)
    # The bits say whether the wall clock repeats this time, and whether this is the first time
    ba = t.tzFields >> 19 & 1 == 1 && t.tzFields >> 20 & 1 == 0 ? 2 : 1
    return Dict("time" => [Dates.year(t), t.month, t.dayOfMonth, t.hour, t.minute, t.second, 0, 1, timeZoneName(t), ba])
end

function zones(; a, zones)
    time, repeated = read_local(a)
    date, cards = DateCoords(time), []
    for zone in split(zones, ',', keepempty=false)
        t = try
            translate(time, tz=zone)
        catch problem # There is no such zone, or it would be before the Big Bang or after the last year
            problem isa DatetimeError || rethrow()
            continue
        end
        here = DateCoords(t)
        push!(cards, Dict("zone" => timeZoneName(t), "hour" => t.hour, "minute" => t.minute, "second" => t.second, "date" => text(here),
            "day" => order(here, date), "offset" => totalSeconds(utcOffset(t)), "saving" => t.sToWMinutes))
    end
    return Dict("utc" => text(UTCDatetime(time)), "repeated" => repeated, "cards" => cards)
end

function arithmetic(; a, b, n, unit, next)
    amount, repeated = whole(n), Dict("a" => false, "b" => false)
    start() = ((time, repeated["a"]) = read_local(a); time)
    finish() = ((time, repeated["b"]) = read_local(b); time)
    unit == "weeks" && ((amount, unit) = (7amount, "days"))
    length = [Symbol(unit) => amount]
    exact = unit in ("months", "years") ? Dict("error" => "A month or a year has no exact length") : attempt(() -> start() + TAIRelDatetime(; length...))
    period = attempt(() -> start() + RelCalCoords(; length..., endOfMonth=next == "1" ? NDONM : LDOM))
    return Dict("exact" => exact, "period" => period, "exactBetween" => attempt(() -> finish() - start()),
        "periodBetween" => attempt(() -> CalCoords(finish()) - CalCoords(start())), "repeatedA" => repeated["a"], "repeatedB" => repeated["b"])
end

function compare(; a, b)
    a, b = UTCDatetime(first(read_local(a))), UTCDatetime(first(read_local(b)))
    side(t) = Dict("text" => text(t), "size" => uncertaintySeconds(t))
    return Dict("a" => side(a), "b" => side(b), "difference" => difference(b, a), "tests" => [f(a, b) for (_, f) in COMPARISONS],
        "codes" => ["a $name b" for (name, _) in COMPARISONS])
end

function calendar(; year, month, day, calendar)
    dates = DateCoords[]
    for i in 1:31
        try
            push!(dates, DateCoords(whole(month), i, whole(year); calendar=whole(calendar)))
        catch problem
            problem isa DatetimeError || rethrow()
        end
    end
    isempty(dates) && return Dict("error" => "This month is before the Big Bang or after the last year")
    date = dates[something(findfirst(date -> date.dayOfMonth == whole(day), dates), 1)]
    on(other) = first(values(attempt(() -> asCalendar(date, other))))
    return Dict("days" => [[d.dayOfMonth, weekday(d)] for d in dates], "day" => date.dayOfMonth, "text" => text(date), "weekday" => weekday(date),
        "dayOfYear" => Dates.dayofyear(date), "others" => on.([0, 1, 2, 17520902, 19180131, 19230215]))
end

function leaps()
    found = []
    for year in 1972:2029, (month, day) in ((6, 30), (12, 31))
        leap = try
            UTCDatetime(y=year, m=month, d=day, h=23, min=59, s=60)
        catch problem # An ordinary day
            problem isa DatetimeError || rethrow()
            continue
        end
        start = leap - TAIRelDatetime(s=3)
        ticks = [[text(DateCoords(t)), t.hour, t.minute, t.second, round(Int, totalSeconds(t - start))] for t in start:TAIRelDatetime(s=1):start + TAIRelDatetime(s=8)]
        push!(found, Dict("date" => text(DateCoords(leap)), "year" => year, "month" => month, "ticks" => ticks))
    end
    return Dict("leaps" => found)
end

function timeline()
    today = Dates.now(UTCDatetime; precision=:second, uncertainty=1)
    return Dict("events" => map(EVENTS) do code
        t = Core.eval(Main, Meta.parse(code))
        years = difference(t, today) / (365.2425 * 86400)
        tai = string(t.tai.seconds) * lpad(t.tai.attoseconds, 18, '0')
        Dict("code" => code, "text" => text(t), "years" => years, "distance" => text(years < 0 ? today - t : t - today), "tai" => replace(tai, r"^0+(?=.)" => ""))
    end)
end

const ANSWERS = Dict(string(f) => f for f in (ping, info, tour, now, zones, arithmetic, compare, calendar, leaps, timeline))

# The server and the window ------------------------------------------------------------------------------------------

json(x::Union{AbstractDict}) = "{" * join((json(string(key)) * ":" * json(value) for (key, value) in x), ",") * "}"
json(x::Union{AbstractVector,Tuple}) = "[" * join(json.(x), ",") * "]"
json(x::AbstractString) = "\"" * replace(x, "\\" => "\\\\", "\"" => "\\\"", "\n" => "\\n") * "\""
json(x::Bool) = x ? "true" : "false"
json(x::Unsigned) = string(Int(x))
json(x::Real) = isfinite(x) ? string(x) : "0"

decode(value) = String(let bytes = UInt8[], i = 1, raw = codeunits(replace(value, '+' => ' '))
    while i <= length(raw)
        if raw[i] == UInt8('%') && i + 2 <= length(raw)
            push!(bytes, parse(UInt8, String(raw[i+1:i+2]), base=16))
            i += 3
        else
            push!(bytes, raw[i])
            i += 1
        end
    end
    bytes
end)

const WEB = joinpath(@__DIR__, "web")
const FILES = Dict("/" => ("index.html", "text/html"), "/style.css" => ("style.css", "text/css"), "/app.js" => ("app.js", "text/javascript"), "/code.js" => ("code.js", "text/javascript"),
    "/text.json" => ("text.json", "application/json"))
const ONE_AT_A_TIME = ReentrantLock() # Since check changes where Julia prints
const STOP_AT = Ref(Inf)

function answer(name, query)
    start = time_ns()
    result = try
        values = Dict(Symbol(decode(first(pair))) => decode(last(pair)) for pair in split.(split(query, '&', keepempty=false), '=', limit=2))
        lock(() -> ANSWERS[name](; values...), ONE_AT_A_TIME)
    catch problem
        problem isa DatetimeError ? merge(Dict{String,Any}("error" => problem.message), name == "zones" ? Dict("repeated" => false) : Dict()) : Dict("problem" => sprint(showerror, problem))
    end
    return json(merge(Dict{String,Any}(result), Dict("ms" => (time_ns() - start) / 1e6)))
end

function serve(connection)
    request = split(readline(connection), ' ')
    while !isempty(readline(connection)) end # The headers
    length(request) < 2 && return
    path, query = (split(request[2], '?', limit=2)..., "")
    status, kind = "200 OK", "application/json"
    if path == "/api/quit" # The page is closing.  Stop soon, unless there is another request, such as when it is reloaded.
        STOP_AT[] = time() + 3
        body = "{}"
    else
        STOP_AT[] = Inf
        if haskey(FILES, path)
            file, kind = FILES[path]
            body = read(joinpath(WEB, file), String)
        elseif startswith(path, "/api/")
            body = answer(path[6:end], query)
        else
            status, body = "404 Not Found", "{}"
        end
    end
    write(connection, "HTTP/1.1 $status\r\nContent-Type: $kind; charset=utf-8\r\nContent-Length: $(sizeof(body))\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n", body)
end

function open_window(address)
    folders = [get(ENV, name, "") for name in ("ProgramFiles(x86)", "ProgramFiles", "LocalAppData")]
    browsers = [joinpath(folder, name) for name in ("Microsoft\\Edge\\Application\\msedge.exe", "Google\\Chrome\\Application\\chrome.exe") for folder in folders]
    append!(browsers, ["/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge"])
    append!(browsers, filter(!isnothing, Sys.which.(["google-chrome", "chromium", "microsoft-edge"])))
    found = findfirst(isfile, browsers)
    command = found !== nothing ? `$(browsers[found]) --app=$address --window-size=1240,840` :
        Sys.iswindows() ? `cmd /c start $address` : Sys.isapple() ? `open $address` : `xdg-open $address`
    run(pipeline(command, stdout=devnull, stderr=devnull), wait=false)
end

function main()
    option = findfirst(==("--port"), ARGS)
    server = listen(ip"127.0.0.1", option === nothing ? 0 : parse(Int, ARGS[option+1]))
    address = "http://127.0.0.1:$(Int(getsockname(server)[2]))/"
    println("The demonstration is at $address\nIt stops when you close its window, or press Ctrl+C here.")
    flush(stdout)
    @async while isopen(server)
        connection = accept(server)
        @async try
            serve(connection)
        catch problem # The browser closed the connection
            problem isa Base.IOError || showerror(stderr, problem)
        finally
            close(connection)
        end
    end
    always = "--serve" in ARGS
    always || open_window(address)
    try
        while always || time() < STOP_AT[]
            sleep(0.2)
        end
    catch problem
        problem isa InterruptException || rethrow()
    end
    close(server)
end

main()
