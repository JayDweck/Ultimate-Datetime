#include <stdlib.h>
#include <R.h>
/* An internal error of the library is an error in R, and does not end R */
#define abort() Rf_error("Internal error in Ultimate Datetime, line %d of LocalDatetime.c", __LINE__)
#include "../../LocalDatetimeDLL/LocalDatetime.c"
