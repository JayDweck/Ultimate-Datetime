#include "LocalDatetimeDLL/LocalDatetime.h"
/* The second file of check_edge_cases.c, to check that two files of a program can include the headers */
int sumFromSecondFile(void)
{
	return max(1, 2) + (int)getFrame(1u << 16);
}
