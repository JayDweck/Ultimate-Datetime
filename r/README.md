# Ultimate Datetime for R

Everything works on whole vectors, and can be a column of a data frame. It needs R 4.2 or later:

```r
install.packages("ultimatedatetime", repos = c("https://jaydweck.r-universe.dev", "https://cloud.r-project.org"))
```

To install it from the project folder instead, you need R's tools for compiling packages (Rtools on Windows). The package compiles the C library itself. Then `install.packages("./r", repos = NULL, type = "source")`.

```r
library(ultimatedatetime)
meet <- local_datetime(2019, 7, 23, 10, zone = "America/New_York", precision = "minute", uncertainty = 1)
to_zone(meet, "Asia/Kathmandu") # 23-Jul-2019 19:45 ± 1 minute Asia/Kathmandu
```

[Chapter 16 of the manual](https://github.com/JayDweck/Ultimate-Datetime/blob/master/MANUAL.md#16-r) says how to use it. To run the tests, install the package, then:

```sh
cd r/tests
Rscript test.R
```
