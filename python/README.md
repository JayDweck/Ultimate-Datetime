# Ultimate Datetime for Python

Dates and times from the Big Bang to the year 100 billion, with precision, uncertainty, leap seconds, time zones and historical calendars.

```python
from ultimate_datetime import LocalDatetime, Precision, RelCalCoords

meet = LocalDatetime(2019, 7, 23, 10, zone="America/New_York", precision=Precision.MINUTE, uncertainty=1)
print(meet.to_zone("Asia/Kathmandu"))    # 23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
print(meet + RelCalCoords(months=1))     # 23-Aug-2019 10:00 ± 1 minute America/New_York
```

It needs 64-bit Python 3.9 or later, on Windows, Linux or macOS.

## Install

```sh
pip install ultimate-datetime
```

Add `[numpy]` to the name to use whole arrays. On Linux, this is for systems with glibc 2.17 or later, so not for Alpine.

## Install from the source

First build the C libraries: the **Release, x64** configuration of `Ultimate Datetime.sln` on Windows, or `sh build.sh` on Linux and macOS. Then, in the project folder:

```sh
pip install ./python
```

This copies the libraries into the installed package. If there is a C compiler, it also builds an extension that makes the package about 4 times faster. Otherwise the package uses `ctypes`, which gives the same answers more slowly. `ultimate_datetime.implementation` is `"compiled"` or `"ctypes"`, and the environment variable `ULTIMATE_DATETIME_IMPLEMENTATION` chooses one. To use the project folder directly instead, run `pip install -e ./python`.

To use libraries from somewhere else, set `ULTIMATE_DATETIME_LIBRARY` to their folder.

## NumPy arrays

`ultimate_datetime.arrays` works on whole arrays of dates and times. It needs NumPy, which the rest of the package does not.

```python
import numpy as np
from ultimate_datetime import RelCalCoords
from ultimate_datetime.arrays import UTCDatetimeArray

times = UTCDatetimeArray.from_datetime64(np.array(["2019-01-31", "2020-01-31"], "M8[D]"))
print((times + RelCalCoords(months=1)).day)    # [28 29]
```

## Documentation

[Chapter 15 of the manual](https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md#15-python) is about Python. The rest of the manual explains the ideas, which are the same in every language.

## Test

```sh
cd python
python -m unittest discover tests
```

`test_implementations.py` checks that the two versions give the same results for thousands of random operations. `test_arrays.py` checks that arrays give the same results as single values, and is skipped without NumPy.
