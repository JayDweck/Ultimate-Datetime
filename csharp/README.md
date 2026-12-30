# Ultimate Datetime for C#

`UltimateDatetime` works with .NET 5 or later, .NET Core 2.0 or later, and .NET Framework 4.6.1 or later, in 64-bit programs. Build the C libraries first, then add a reference to `UltimateDatetime/UltimateDatetime.csproj`.

```csharp
using UltimateDatetime;

var meet = new LocalDatetime("America/New_York", 2019, 7, 23, 10, precision: Precision.Minute, uncertainty: 1);
Console.WriteLine(meet.ToZone("Asia/Kathmandu")); // 23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
```

Chapter 18 of [MANUAL.md](../MANUAL.md) says how to use it. To run the tests:

```sh
dotnet run --project csharp/Tests -c Release
```
