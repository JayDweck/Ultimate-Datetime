# Ultimate Datetime for C++

One header file, `ultimate_datetime.hpp`, for C++17 or later. It uses the C libraries, so build those first, or use CMake, which builds them too.

```cpp
#include "ultimate_datetime.hpp"
#include <iostream>
using namespace ultimate_datetime;

int main()
{
	LocalDatetime meet({ 2019, 7, 23, 10 }, "America/New_York", Options().precision(Precision::Minute, 1));
	std::cout << meet.toZone("Asia/Kathmandu") << "\n"; // 23-Jul-2019 19:45 +/- 1 minute Asia/Kathmandu
}
```

Chapter 17 of [MANUAL.md](../MANUAL.md) says how to build a program and use it. To run the tests:

```sh
cmake -S cpp -B build/cpp
cmake --build build/cpp --config Release
ctest --test-dir build/cpp -C Release --output-on-failure
```
