cmake_minimum_required(VERSION 3.22...3.30)

project(hola-graph VERSION "${SKBUILD_PROJECT_VERSION}" LANGUAGES CXX)

# Build adaptagrams if not present. Plain CMake and git, not scripts/setup.sh,
# so the build needs no bash or make on Windows.
set(ADAPTAGRAMS_DIR "${CMAKE_SOURCE_DIR}/thirdparty/adaptagrams")
set(ADAPTAGRAMS_SRC "${CMAKE_SOURCE_DIR}/build/adaptagrams")

function(adaptagrams_run)
    execute_process(COMMAND ${ARGN} RESULT_VARIABLE result)
    if(NOT result EQUAL 0)
        message(FATAL_ERROR "adaptagrams setup failed: ${ARGN}")
    endif()
endfunction()

if(NOT EXISTS "${ADAPTAGRAMS_DIR}")
    find_package(Git REQUIRED)

    if(NOT EXISTS "${ADAPTAGRAMS_SRC}")
        message(STATUS "Cloning adaptagrams (aksem)")
        adaptagrams_run("${GIT_EXECUTABLE}" -c core.autocrlf=false
            clone --depth 1 --branch aksem
            https://github.com/free-utils-hdl/adaptagrams.git
            "${ADAPTAGRAMS_SRC}")
    endif()

    if(NOT EXISTS "${ADAPTAGRAMS_SRC}/cola/libdialect/nodeplacement.cpp")
        message(FATAL_ERROR
            "adaptagrams source at ${ADAPTAGRAMS_SRC} is not the expected aksem checkout; "
            "remove the stale checkout and rebuild")
    endif()

    # Build adaptagrams with this build's generator and toolchain, so MSVC,
    # MinGW and macOS arch settings match the extension module.
    # Static libraries and lib/include install dirs match src/CMakeLists.txt.
    set(ADAPTAGRAMS_ARGS
        -DBUILD_SHARED_LIBS=OFF
        -DCMAKE_INSTALL_LIBDIR=lib
        -DCMAKE_INSTALL_INCLUDEDIR=include
        -G "${CMAKE_GENERATOR}")
    if(CMAKE_GENERATOR_PLATFORM)
        list(APPEND ADAPTAGRAMS_ARGS -A "${CMAKE_GENERATOR_PLATFORM}")
    endif()
    if(CMAKE_GENERATOR_TOOLSET)
        list(APPEND ADAPTAGRAMS_ARGS -T "${CMAKE_GENERATOR_TOOLSET}")
    endif()
    set(forwarded CMAKE_MAKE_PROGRAM CMAKE_OSX_ARCHITECTURES
                  CMAKE_OSX_DEPLOYMENT_TARGET)
    if(NOT CMAKE_GENERATOR MATCHES "Visual Studio")
        list(APPEND forwarded CMAKE_CXX_COMPILER)
    endif()
    foreach(var IN LISTS forwarded)
        if(${var})
            # Escape ';' so a list value such as "arm64;x86_64" stays one argument.
            string(REPLACE ";" "\;" value "${${var}}")
            list(APPEND ADAPTAGRAMS_ARGS "-D${var}=${value}")
        endif()
    endforeach()

    message(STATUS "Building adaptagrams")
    adaptagrams_run("${CMAKE_COMMAND}" -S "${ADAPTAGRAMS_SRC}/cola"
        -B "${ADAPTAGRAMS_SRC}/build" ${ADAPTAGRAMS_ARGS})
    adaptagrams_run("${CMAKE_COMMAND}" --build "${ADAPTAGRAMS_SRC}/build"
        --config Release --parallel)
    adaptagrams_run("${CMAKE_COMMAND}" --install "${ADAPTAGRAMS_SRC}/build"
        --config Release --prefix "${ADAPTAGRAMS_DIR}")
endif()

# Set default build type
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "Choose the type of build." FORCE)
    set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS "Debug" "Release" "MinSizeRel" "RelWithDebInfo")
endif()

# Find Python and pybind11
find_package(Python 3.10 COMPONENTS Interpreter Development.Module REQUIRED)
find_package(pybind11 CONFIG REQUIRED)

# Add source subdirectory
add_subdirectory(src)
