cmake_minimum_required(VERSION 3.16)
project(airt_capture LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# SoapySDR's headers and library come from the pixi environment
find_package(SoapySDR REQUIRED)

add_executable(capture capture.cpp)
target_link_libraries(capture PRIVATE SoapySDR)
