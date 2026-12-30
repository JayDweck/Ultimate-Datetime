# Ultimate Datetime for R

Everything works on whole vectors, and can be a column of a data frame. The package compiles the C library itself, so it only needs R 4.2 or later and R's tools for compiling packages (Rtools on Windows). In R, in the project folder:

```r
install.packages("./r", repos = NULL, type = "source")

library(ultimatedatetime)
meet <- local_datetime(2019, 7, 23, 10, zone = "America/New_York", precision = "minute", uncertainty = 1)
to_zone(meet, "Asia/Kathmandu") # 23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
```

Chapter 19 of [MANUAL.md](../MANUAL.md) says how to use it. To run the tests, install the package, then:

```sh
cd r/tests
Rscript test.R
```
