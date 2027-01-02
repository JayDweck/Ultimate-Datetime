# Open the C libraries
const libraryPrefix = Sys.iswindows() ? "" : "lib"
libraryPath(folder, name) = joinpath(folder, libraryPrefix * name * "." * Libdl.dlext)
# Time the newest library in a folder was built, or 0 if either is missing
function buildTime(folder)
  paths = [libraryPath(folder, "UltimateDatetimeDLL"), libraryPath(folder, "LocalDatetimeDLL")]
  return all(isfile, paths) ? maximum(mtime, paths) : 0.0
end
# The libraries that Julia downloaded with the registered package, or nothing.  The package in the project has no Artifacts.toml.
function downloadedFolder()
  list = joinpath(@__DIR__, "..", "Artifacts.toml")
  isfile(list) || return nothing
  include_dependency(list)
  hash = artifact_hash("libraries", list)
  hash === nothing && error("There is no C library for this computer.  Ultimate Datetime needs 64-bit Windows, Linux with glibc, or macOS.")
  return artifact_path(hash)
end
# Set ULTIMATE_DATETIME_LIBRARY to use the libraries in another folder.  Otherwise, they are in the project that has this package.
#   On Windows, use the Release build, which is several times faster, unless the Debug build is newer.
function libraryFolder()
  chosen = get(ENV, "ULTIMATE_DATETIME_LIBRARY", "")
  downloaded = isempty(chosen) ? downloadedFolder() : nothing
  downloaded === nothing || return downloaded
  project = joinpath(@__DIR__, "..", "..")
  folders = !isempty(chosen) ? [chosen] : Sys.iswindows() ? [joinpath(project, "x64", "Release"), joinpath(project, "x64", "Debug")] : [joinpath(project, "build")]
  newest = argmax(buildTime, folders)
  buildTime(newest) > 0.0 || error("The C libraries were not found in $(join(abspath.(folders), " or ")).  On Windows, run build.bat.  " *
    "On Linux or macOS, run build.sh.")
  return newest
end
# These must be constants, so that each ccall only finds its function the first time it is called
const UDTPath = abspath(libraryPath(libraryFolder(), "UltimateDatetimeDLL"))
const LocPath = abspath(libraryPath(dirname(UDTPath), "LocalDatetimeDLL"))
# Julia saves a compiled copy of this package.  Make it again when the libraries change, as the sizes of the types come from them.
include_dependency(UDTPath)
include_dependency(LocPath)
function openLibraries()
  Libdl.dlopen(UDTPath) # Required by LocalDatetimeDLL, so must be opened first
  Libdl.dlopen(LocPath)
end
openLibraries()
__init__() = openLibraries()
