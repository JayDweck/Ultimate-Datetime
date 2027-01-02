# Build the PostgreSQL extension on Linux or macOS: make && sudo make install && make installcheck
# For Windows, use build.bat.  To choose a version of PostgreSQL, add PG_CONFIG=/path/to/pg_config.
MODULE_big = ultimate_datetime
OBJS = ultimate_datetime_pg.o ultimate_datetime_uncertain.o UltimateDatetime.o LocalDatetime.o
EXTENSION = ultimate_datetime
DATA = ultimate_datetime--1.0.sql ultimate_datetime--1.0--1.1.sql
REGRESS = ultimate_datetime uncertain
PG_CPPFLAGS = -I$(srcdir)/..

PG_CONFIG ?= pg_config
PGXS := $(shell $(PG_CONFIG) --pgxs)
# The library is part of the extension, so use its own functions even if another copy is loaded
ifeq ($(shell uname -s), Linux)
SHLIB_LINK += -Wl,-Bsymbolic
endif
SHLIB_LINK += -lm
# Bitcode is only for inlining the functions in queries, and would need Clang
override with_llvm = no
include $(PGXS)

# The style of the library is not PostgreSQL's
override CFLAGS += -Wno-declaration-after-statement -Wno-missing-braces -Wno-unused-variable -Wno-unused-but-set-variable -Wno-missing-prototypes

UltimateDatetime.o: $(srcdir)/../UltimateDatetimeDLL/UltimateDatetime.c $(srcdir)/../UltimateDatetimeDLL/UltimateDatetime.h
	$(CC) $(CFLAGS) $(CFLAGS_SL) -I$(srcdir)/.. -c -o $@ $<

LocalDatetime.o: $(srcdir)/../LocalDatetimeDLL/LocalDatetime.c $(wildcard $(srcdir)/../LocalDatetimeDLL/*.h) $(srcdir)/../UltimateDatetimeDLL/UltimateDatetime.h
	$(CC) $(CFLAGS) $(CFLAGS_SL) -I$(srcdir)/.. -c -o $@ $<

ultimate_datetime_pg.o ultimate_datetime_uncertain.o: $(srcdir)/ultimate_datetime_pg.h $(srcdir)/../UltimateDatetimeDLL/UltimateDatetime.h $(srcdir)/../LocalDatetimeDLL/LocalDatetime.h
