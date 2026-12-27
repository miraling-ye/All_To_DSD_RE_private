cmake_minimum_required(VERSION 3.22.1)
project("alltodsd_native" LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_library(alltodsd_native SHARED
    realtime_dsp.cpp
    uac2_usb_dsd.cpp
    direct_player.cpp
    native_bridge.cpp
)

target_compile_options(alltodsd_native PRIVATE
    -O3
    -ffp-contract=off
    -fvisibility=hidden
    -Wall
    -Wextra
    -Wno-unused-parameter
)

find_library(log-lib log)
target_link_libraries(alltodsd_native ${log-lib})
