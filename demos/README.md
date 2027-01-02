# Demonstrations

These programs show what Ultimate Datetime can do. They are the same in C, C++, C#, Python, R and Julia, and each one uses its own language for every date.

## All of the languages in one window

On Windows, double-click `demos\launcher.bat`. Anywhere, run this in the project folder, after you [build the C library](../MANUAL.md#build-the-c-library):

```sh
python demos/launcher.py
```

The buttons at the top left change the language, and stay on the same page. The time that each answer took is at the bottom left. The launcher needs Python 3.9 or later. It starts each of the other languages when you first choose it, and turns off any that are not installed. It builds the programs in C, C++ and C# for you, which takes about half a minute the first time.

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

## One language

These need only their own language. R also needs its package.

On Windows, double-click the batch file in the `demos` folder. Those for C and C++ build the program with Visual Studio first.

| Language | Windows | Anywhere |
|---|---|---|
| C | `c_demo.bat` | See below |
| C++ | `cpp_demo.bat` | See below |
| C# | `csharp_demo.bat` | `dotnet run --project demos/csharp -c Release` |
| Python | `python_demo.bat` | `python demos/python_demo.py` |
| R | `r_demo.bat` | `Rscript demos/r_demo.R`, or `source("demos/r_demo.R")` in R |
| Julia | `julia_demo.bat` | `julia demos/julia_demo.jl` |

```sh
cmake -S demos -B build/demos
cmake --build build/demos
./build/demos/Release/c_demo      # or cpp_demo
```

There is also [another in C#](../csharp/README.md#demonstration), with similar pages, that uses WPF.

The program opens its own window with Edge or Chrome, or a page in your browser if you have neither. It stops when you close the window. The pages come from the program itself, and nothing uses the internet or can be reached from another computer.

## As a web page

`javascript_demo.js` answers the questions in the browser itself, so no other program is needed. After `javascript/build.sh`, this makes the page and shows it:

```sh
python demos/make_site.py build/site --open
```

The files in `build/site` can go on any web server. GitHub publishes them at <https://jaydweck.github.io/Ultimate-Datetime/> after each change on `master`. `python demos/test_site.py` compares its answers with those of Python, presses every button, and opens every page on a narrow screen with and without the internet.

People can install the page as an app, which then also works without the internet:

- **iPhone or iPad:** in Safari, select **Share**, then **Add to Home Screen**.
- **Android:** in Chrome, select **Install as an app** at the bottom of the page.
- **Windows, macOS or Linux:** in Edge or Chrome, select **Install as an app** at the bottom left.

`web/install` has the files for this, which only the web page uses. `sw.js` keeps the copy on the device. After a change, the browser gets the new version when the page is opened, and shows it the next time.

## Python's two versions

The switch below the languages changes between the compiled and `ctypes` versions of the Python package. The answers are the same. The Speed page compares the two. If you have no C compiler, only `ctypes` is there.

## Test

```sh
python demos/test_demos.py
```

Most pages also show the code for what you just did, in the chosen language. `web/code.js` writes it, for all of the languages, from the values on the page. It is an illustration: the pages never run it. After a change to it, run `python demos/test_code.py`, which runs the code for some examples and checks the results beside it.

This asks every language the same questions, checks that the answers are the same, then presses every button on every page.
