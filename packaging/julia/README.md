# UltimateDatetime.jl

Dates and times from the Big Bang to the year 100 billion, to a resolution of one attosecond, with precision, uncertainty, leap seconds, time zones and historical calendars.

```julia
using Pkg
Pkg.add("UltimateDatetime")
```

```julia
julia> using UltimateDatetime

julia> meet = LocalDatetime(7, 23, 2019, "America/New_York"; hour=10, precision=:minute, uncertainty=1)
23-Jul-2019 10:00 ± 1 minute America/New_York

julia> meet + RelCalCoords(months=1)
23-Aug-2019 10:00 ± 1 minute America/New_York
```

It needs Julia 1.10 or later, on 64-bit Windows, Linux (x64 or ARM64, with glibc 2.29 or later) or macOS 11 or later. Julia downloads the C library that does the work.

- [How to use it from Julia](https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md#14-julia)
- [The project](https://github.com/JayDweck/Ultimate-Datetime), which also has the library for C, C++, C#, Python, R and PostgreSQL

The files here are made from that project by `packaging/make_julia.py`. Please report problems and suggest changes [there](https://github.com/JayDweck/Ultimate-Datetime/issues).
