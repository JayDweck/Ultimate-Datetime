# Time per operation from Julia, including the call overhead.  Usage: julia benchmark.jl
include(joinpath(length(ARGS) > 0 ? ARGS[1] : joinpath(@__DIR__, "..", "..", "Julia Integration"), "UltimateDT.jl"))
using .UltimateDatetime
const N = 2000
u = [UTCDatetime(y=1975+i%60, m=1+i%12, d=1+i%28, h=i%24) for i in 1:N]
p = [UTCDatetime(y=1975+i%60, m=1+i%12, d=1+i%28, h=i%24, p=0, u=5) for i in 1:N]
l = [LocalDatetime(x, "America/New_York") for x in u]
c = [CalCoords(1+i%12, 1+i%28, 1975+i%60) for i in 1:N]
each(f, v) = (for x in v; f(x); end)
pairs2(f, v) = (n = 0; for i in 1:length(v)-1; n += f(v[i], v[i+1]); end; n)
function bench(name, f)
    f()
    println("BENCH ", rpad(name, 40), lpad(round(Int, minimum(@elapsed(f()) for _ in 1:15) / N * 1e9), 7), " ns")
end
const day = TAIRelDatetime(d=1)
const month = RelCalCoords(m=1)
bench("compare UTCDatetime midpoints", () -> pairs2(<′, u))
bench("compare UTCDatetime, must be less", () -> pairs2(<, p))
bench("compare LocalDatetime midpoints", () -> pairs2(<′, l))
bench("create UTCDatetime", () -> (for i in 1:N; UTCDatetime(y=1975+i%60, m=1+i%12, d=1+i%28, h=i%24); end))
bench("subtract UTCDatetimes", () -> (for i in 1:N-1; u[i] - u[i+1]; end))
bench("UTCDatetime + 1 day", () -> each(x -> x + day, u))
bench("CalCoords + 1 month", () -> each(x -> x + month, c))
bench("LocalDatetime from UTCDatetime", () -> each(x -> LocalDatetime(x, "America/New_York"), u))
bench("translate LocalDatetime", () -> each(x -> translate(x, tz="Asia/Tokyo"), l))
bench("LocalDatetime + 1 month", () -> each(x -> x + month, l))
