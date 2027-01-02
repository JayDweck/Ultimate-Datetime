# R-universe runs this in its own copy of the project, before it builds the package.  Do not run it in yours, as it changes src.
# The package must contain the C library, whose source files are in other folders here.  make_downloads.py does the same for a release.
for (name in c("UltimateDatetimeDLL", "LocalDatetimeDLL")) {
    target <- file.path("src", "library", name)
    dir.create(target, recursive = TRUE)
    files <- list.files(file.path("..", name), "[.][ch]$", full.names = TRUE)
    stopifnot(length(files) > 0, file.copy(files, target))
}
for (path in list.files("src", "[.]c$", full.names = TRUE)) {
    text <- readLines(path)
    stopifnot(sum(grepl("../../", text, fixed = TRUE)) == 1)
    writeLines(sub("../../", "library/", text, fixed = TRUE), path)
}
