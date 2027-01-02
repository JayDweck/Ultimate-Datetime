# Ultimate Datetime

Dates and times from the Big Bang to the year 100 billion, to a resolution of one attosecond, with precision, uncertainty, leap seconds, time zones and historical calendars.

```csharp
using UltimateDatetime;

var meet = new LocalDatetime("America/New_York", 2019, 7, 23, 10, precision: Precision.Minute, uncertainty: 1);
Console.WriteLine(meet.ToZone("Asia/Kathmandu"));       // 23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
Console.WriteLine(meet + new RelCalCoords(months: 1));  // 23-Aug-2019 10:00 ± 1 minute America/New_York
```

It works with .NET 5 or later, .NET Core 2.0 or later, and .NET Framework 4.6.1 or later, in **64-bit** programs. The package includes the C library that does the work, for:

| System | Processor |
|---|---|
| Windows | x64 |
| Linux, with glibc 2.29 or later (so not Alpine) | x64, ARM64 |
| macOS 11 or later | Apple silicon, Intel |

- [How to use it from C#](https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md#13-c)
- [Source, and the same library for C, C++, Python, R, Julia and PostgreSQL](https://github.com/JayDweck/Ultimate-Datetime)
