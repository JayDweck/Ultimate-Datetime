# Build the C++ demonstration, and the C libraries that it uses:
#
#   cmake -S demos -B build/demos
#   cmake --build build/demos --config Release
#
# On Windows, cpp_demo.bat does this, then starts it.
cmake_minimum_required(VERSION 3.15)
project(ultimate_datetime_demo LANGUAGES C CXX)
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
	set(CMAKE_BUILD_TYPE Release)
endif()
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/$<CONFIG>) # The DLLs must be next to the program
add_subdirectory(../cpp ultimate_datetime)
find_package(Threads REQUIRED)
add_executable(cpp_demo cpp_demo.cpp)
target_link_libraries(cpp_demo PRIVATE ultimate_datetime Threads::Threads $<$<PLATFORM_ID:Windows>:ws2_32> $<$<PLATFORM_ID:Windows>:shell32>)
target_compile_definitions(cpp_demo PRIVATE WEB_FOLDER="${CMAKE_CURRENT_SOURCE_DIR}/web")
if(MSVC)
	target_compile_options(cpp_demo PRIVATE /W4 /WX /permissive-)
else()
	target_compile_options(cpp_demo PRIVATE -Wall -Wextra -Werror)
endif()
