# Ultimate Datetime for Python

Dates and times from the Big Bang to the year 100 billion, with precision, uncertainty, leap seconds, time zones and historical calendars.

```python
from ultimate_datetime import LocalDatetime, Precision, RelCalCoords

meet = LocalDatetime(2019, 7, 23, 10, zone="America/New_York", precision=Precision.MINUTE, uncertainty=1)
print(meet.to_zone("Asia/Kathmandu"))    # 23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
print(meet + RelCalCoords(months=1))     # 23-Aug-2019 10:00 ± 1 minute America/New_York
```

It needs 64-bit Python 3.9 or later. No compiler or other package is needed at run time.

## Install

First build the C libraries: the **Release, x64** configuration of `Ultimate Datetime.sln` on Windows, or `sh build.sh` on Linux and macOS. Then, in the project folder:

```sh
pip install ./python
```

This copies the libraries into the installed package. To use the project folder directly instead, run `pip install -e ./python`.

To use libraries from somewhere else, set `ULTIMATE_DATETIME_LIBRARY` to their folder.

## Documentation

Chapter 15 of [MANUAL.md](../MANUAL.md) is about Python. The rest of the manual explains the ideas, which are the same in every language.

## Test

```sh
cd python
python -m unittest discover tests
```
