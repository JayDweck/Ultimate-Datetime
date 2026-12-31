# Build the C and C++ demonstrations, and the C libraries that they use:
#
#   cmake -S demos -B build/demos
#   cmake --build build/demos --config Release
#
# On Windows, c_demo.bat and cpp_demo.bat do this, then start one.
cmake_minimum_required(VERSION 3.15) # For MSVC_RUNTIME_LIBRARY
project(ultimate_datetime_demos LANGUAGES C CXX)
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
	set(CMAKE_BUILD_TYPE Release)
endif()
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/$<CONFIG>) # The DLLs must be next to the programs
add_subdirectory(../cpp ultimate_datetime)
find_package(Threads REQUIRED)
add_executable(c_demo c_demo.c)
add_executable(cpp_demo cpp_demo.cpp)
target_include_directories(c_demo SYSTEM PRIVATE ..) # Without the warnings about the headers of the library
target_link_libraries(c_demo PRIVATE LocalDatetimeDLL UltimateDatetimeDLL)
target_link_libraries(cpp_demo PRIVATE ultimate_datetime)
foreach(demo c_demo cpp_demo)
	target_link_libraries(${demo} PRIVATE Threads::Threads)
	target_compile_definitions(${demo} PRIVATE WEB_FOLDER="${CMAKE_CURRENT_SOURCE_DIR}/web")
	if(WIN32)
		target_link_libraries(${demo} PRIVATE ws2_32 shell32)
	else()
		target_link_libraries(${demo} PRIVATE m)
	endif()
	# Include the C and C++ runtime, in case the one on the computer is older than the compiler
	set_property(TARGET ${demo} PROPERTY MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
	if(MSVC)
		target_compile_options(${demo} PRIVATE /W4 /WX)
		target_compile_definitions(${demo} PRIVATE _CRT_SECURE_NO_WARNINGS)
	else()
		target_compile_options(${demo} PRIVATE -Wall -Wextra -Werror)
	endif()
endforeach()
if(MSVC)
	target_compile_options(c_demo PRIVATE /std:c11 /wd4100 /wd4505)
	target_compile_options(cpp_demo PRIVATE /permissive- /wd4505)
endif()
