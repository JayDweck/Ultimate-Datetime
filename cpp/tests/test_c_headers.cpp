// Check that the C headers can be used from C++, and list the layout of the C structures
#include "../../LocalDatetimeDLL/LocalDatetime.h"
#include <cstddef>
#include <vector>

std::vector<std::size_t> cLayout()
{
#define LAYOUT ::
	return {
#include "layout.inc"
	};
}
std::size_t cTimeZones()
{
	return createUTCDatetime(0, 2019, 7, 23, 0, 0, 0, 0, 0, 99, 0, 0, 1).taiInit == 0 ? numTimeZones : 0;
}
