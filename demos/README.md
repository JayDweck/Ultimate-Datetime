# Demonstrations

These programs show what Ultimate Datetime can do. They are the same in Python, R, C++ and Julia, and each one uses its own language for every date:

| Page | What it shows |
|---|---|
| Guided tour | 45 steps, with the code for each and its result |
| Time zones | One instant on clocks around the world |
| Arithmetic | Adding exactly 24 hours, or a day on the calendar |
| Uncertainty | Two uncertain times, and the 20 ways to compare them |
| Calendars | Months with missing days, and any day on six calendars |
| Leap seconds | A clock that plays through 23:59:60 |
| Timeline | From the oldest stars to the year 99,999,999,999 |
| Speed | Python only: its compiled and `ctypes` versions |

![The time zones page, with a clock for each city](picture.png)

## Start one

Run these in the project folder, after you [build the C library](../MANUAL.md#build-the-c-library). R also needs its package, and Julia needs `Nullables`.

| Language | Command |
|---|---|
| Python | `python demos/python_demo.py` |
| R | `Rscript demos/r_demo.R`, or `source("demos/r_demo.R")` in R |
| Julia | `julia demos/julia_demo.jl` |
| C++ on Windows | Double-click `demos\cpp_demo.bat`, which builds it with Visual Studio and starts it |
| C++ on Linux and macOS | See below |
| C# on Windows | `dotnet run --project csharp/Demo -c Release`, a [separate program](../csharp/README.md#demonstration) with similar pages |

```sh
cmake -S demos -B build/demos
cmake --build build/demos
./build/demos/Release/cpp_demo
```

The program opens its own window with Edge or Chrome, or a page in your browser if you have neither. It stops when you close the window. The pages come from the program itself, and nothing uses the internet or can be reached from another computer.

## Python's two versions

The switch at the top left changes between the compiled and `ctypes` versions of the Python package. The answers are the same. The time that each answer took is at the bottom left, and the Speed page compares the two. If you have no C compiler, only `ctypes` is there.

## Test

```sh
python demos/test_demos.py
```

This asks every language the same questions, checks that the answers are the same, then presses every button on every page.
