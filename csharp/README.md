# Ultimate Datetime for C#

`UltimateDatetime` works with .NET 5 or later, .NET Core 2.0 or later, and .NET Framework 4.6.1 or later, in 64-bit programs. Install it with `dotnet add package UltimateDatetime`. To use this folder instead, build the C libraries first, then add a reference to `UltimateDatetime/UltimateDatetime.csproj`.

```csharp
using UltimateDatetime;

var meet = new LocalDatetime("America/New_York", 2019, 7, 23, 10, precision: Precision.Minute, uncertainty: 1);
Console.WriteLine(meet.ToZone("Asia/Kathmandu")); // 23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
```

## Demonstration

`Demo` is a Windows program that uses WPF, and shows what the library can do. There is also one that runs anywhere, and shares its pages with the other languages: see [demos](../demos/README.md). It has a guided tour, and pages for time zones, arithmetic, uncertainty, calendars, leap seconds and a timeline from the oldest stars to the year 100 billion.

```sh
dotnet run --project csharp/Demo -c Release
```

![The time zones page, with a clock for each city](Demo/picture.png)

## Documentation and tests

Chapter 13 of [MANUAL.md](../MANUAL.md) says how to use it. To run the tests:

```sh
dotnet run --project csharp/Tests -c Release
```
