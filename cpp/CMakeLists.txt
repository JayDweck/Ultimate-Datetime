# Use Ultimate Datetime from a CMake project:
#
#   add_subdirectory(path/to/Ultimate-Datetime/cpp ultimate_datetime)
#   target_link_libraries(myprogram PRIVATE ultimate_datetime)
#
# This also builds the C libraries.  On Windows, copy the DLLs next to your program: see MANUAL.md, chapter 12.
cmake_minimum_required(VERSION 3.15)
project(ultimate_datetime LANGUAGES C CXX)

set(root ${CMAKE_CURRENT_SOURCE_DIR}/..)
add_library(UltimateDatetimeDLL SHARED ${root}/UltimateDatetimeDLL/UltimateDatetime.c)
add_library(LocalDatetimeDLL SHARED ${root}/LocalDatetimeDLL/LocalDatetime.c)
target_link_libraries(LocalDatetimeDLL PRIVATE UltimateDatetimeDLL)
set_target_properties(UltimateDatetimeDLL LocalDatetimeDLL PROPERTIES C_STANDARD 11 C_VISIBILITY_PRESET hidden)
if(MSVC)
	# Include the part of the C runtime that is not in Windows, so that a program needs nothing else
	set_target_properties(UltimateDatetimeDLL LocalDatetimeDLL PROPERTIES MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
	foreach(library UltimateDatetimeDLL LocalDatetimeDLL)
		target_link_options(${library} PRIVATE /NODEFAULTLIB:libucrt$<$<CONFIG:Debug>:d>.lib /DEFAULTLIB:ucrt$<$<CONFIG:Debug>:d>.lib)
	endforeach()
endif()
if(NOT WIN32)
	target_link_libraries(UltimateDatetimeDLL PRIVATE m)
	target_link_libraries(LocalDatetimeDLL PRIVATE m)
endif()

add_library(ultimate_datetime INTERFACE)
target_include_directories(ultimate_datetime INTERFACE ${CMAKE_CURRENT_SOURCE_DIR})
target_compile_features(ultimate_datetime INTERFACE cxx_std_17)
target_link_libraries(ultimate_datetime INTERFACE LocalDatetimeDLL UltimateDatetimeDLL)

if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR)
	set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/$<CONFIG>)
	set_target_properties(UltimateDatetimeDLL LocalDatetimeDLL PROPERTIES RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/$<CONFIG>)
	enable_testing()
	find_package(Threads REQUIRED)
	add_executable(ultimate_datetime_test tests/test.cpp tests/test_c_headers.cpp)
	target_link_libraries(ultimate_datetime_test PRIVATE ultimate_datetime Threads::Threads)
	set_target_properties(ultimate_datetime_test PROPERTIES RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/$<CONFIG>)
	add_test(NAME ultimate_datetime_test COMMAND ultimate_datetime_test)
endif()
