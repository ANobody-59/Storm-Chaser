cmake_minimum_required(VERSION 3.24)

# The mod's version lives here only. It is written into the plugin's file
# details (src/version.rc.in), and a release tag must match it (v1.0.0 -> 1.0.0).
project(StormChaserTwitch VERSION 1.0.0 LANGUAGES CXX)

set(VISE_SDK_INCLUDE_DIR "" CACHE PATH "Path to VISE's sdk/include folder (vise.h)")
if(NOT EXISTS "${VISE_SDK_INCLUDE_DIR}/vise.h")
    message(FATAL_ERROR
        "VISE SDK headers not found. Pass -DVISE_SDK_INCLUDE_DIR=<VISE checkout>/sdk/include")
endif()

add_library(storm_twitch MODULE src/storm_twitch.cpp)
target_include_directories(storm_twitch PRIVATE "${VISE_SDK_INCLUDE_DIR}" src)
target_compile_features(storm_twitch PRIVATE cxx_std_20)

set_target_properties(storm_twitch PROPERTIES
    CXX_EXTENSIONS OFF
    PREFIX ""
    OUTPUT_NAME "storm_twitch"
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/out"
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/out")

if(WIN32)
    # File details (Properties > Details): product name and version must be
    # identical on every build for SignPath's metadata checks.
    configure_file(src/version.rc.in "${CMAKE_BINARY_DIR}/version.rc" @ONLY)
    target_sources(storm_twitch PRIVATE "${CMAKE_BINARY_DIR}/version.rc")
    set_target_properties(storm_twitch PROPERTIES SUFFIX ".asi")
    target_link_libraries(storm_twitch PRIVATE ws2_32)
    target_compile_definitions(storm_twitch PRIVATE WIN32_LEAN_AND_MEAN NOMINMAX _CRT_SECURE_NO_WARNINGS)
endif()

if(MSVC)
    # Static CRT: players don't need the Visual C++ redistributable.
    set_property(TARGET storm_twitch PROPERTY MSVC_RUNTIME_LIBRARY "MultiThreaded")
    target_compile_options(storm_twitch PRIVATE /W4 /permissive- /utf-8 /EHsc /guard:cf)
    target_link_options(storm_twitch PRIVATE /guard:cf /DYNAMICBASE /HIGHENTROPYVA /NXCOMPAT)
else()
    target_compile_options(storm_twitch PRIVATE -Wall -Wextra)
endif()
