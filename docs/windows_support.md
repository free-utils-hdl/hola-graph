# Windows Support Status

**Current Status:** MSVC x64 and MinGW UCRT64 source builds are supported.

Windows wheel builds and wheel tests are enabled in
`.github/workflows/build-wheels.yml` (`windows-latest`, x86_64); Windows source
builds run in `.github/workflows/ci.yml`. The local source build paths below
remain available for development.

## Requirements

### MSVC x64

- Visual Studio Build Tools 2022 or 2026 with the C++ workload (MSVC).
- Python 3.10+ built with MSVC (for example, a conda environment).
- Git.
- CMake and Ninja, included with the Visual Studio Build Tools.

Open **x64 Native Tools Command Prompt for VS 2026** (or run `vcvars64.bat`)
and activate the Python environment before building.

### MinGW UCRT64

- MSYS2 with the UCRT64 toolchain:
  - `mingw-w64-ucrt-x86_64-gcc`
  - `mingw-w64-ucrt-x86_64-cmake`
  - `mingw-w64-ucrt-x86_64-ninja`
- A standard Windows Python 3.10+ environment (for example, conda).
- Git.

Put `C:\msys64\ucrt64\bin` first on `PATH` before running CMake or pip so
CMake selects the UCRT64 `g++.exe` compiler rather than MSVC. From `cmd.exe`:

```cmd
set "PATH=C:\msys64\ucrt64\bin;%PATH%"
```

## Prepare adaptagrams

Both toolchains build the `aksem` branch of
`https://github.com/free-utils-hdl/adaptagrams`. No patch files are needed.
Clone it once, then build the `cola` CMake project as static libraries into
the install prefix consumed by `hola-graph`:

```cmd
git clone --branch aksem https://github.com/free-utils-hdl/adaptagrams.git ..\adaptagrams-aksem
```

Use the build directory and toolchain that match the compiler you are going
to use for hola-graph. The project consumes the installed prefix from
`thirdparty\adaptagrams`; reinstall that prefix when switching between MSVC
and UCRT64.

### Build adaptagrams with MSVC x64

From an x64 Native Tools Command Prompt:

```cmd
cmake -S ..\adaptagrams-aksem\cola -B build\adaptagrams-msvc -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_INSTALL_INCLUDEDIR=include
cmake --build build\adaptagrams-msvc
cmake --install build\adaptagrams-msvc --prefix "%CD%\thirdparty\adaptagrams"
```

This installs MSVC static libraries named `avoid.lib`, `cola.lib`,
`dialect.lib`, `topology.lib` and `vpsc.lib` under `lib\`, with headers under
`include\`. CMake selects the `.lib` names when `MSVC` is the compiler.

Then build and test hola-graph:

```cmd
python -m pip install pybind11 scikit-build-core pytest networkx matplotlib
python -m pip install -e . --no-build-isolation
python -m pytest tests -q
```

### Build adaptagrams with MinGW UCRT64

Make sure `C:\msys64\ucrt64\bin` is first on `PATH` and run:

```cmd
cmake -S ..\adaptagrams-aksem\cola -B build\adaptagrams-ucrt64 -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_INSTALL_INCLUDEDIR=include
cmake --build build\adaptagrams-ucrt64
cmake --install build\adaptagrams-ucrt64 --prefix "%CD%\thirdparty\adaptagrams"
```

This installs static libraries named `libavoid.a`, `libcola.a`,
`libdialect.a`, `libtopology.a` and `libvpsc.a`. CMake links the `.a` names
for non-MSVC compilers.

Then build and test hola-graph with the UCRT64 compiler:

```cmd
python -m pip install pybind11 scikit-build-core pytest networkx matplotlib
python -m pip install -e . --no-build-isolation
python -m pytest tests -q
```

#### UCRT64 runtime DLLs

A MinGW/UCRT64-built `_core*.pyd` depends on these runtime DLLs from MSYS2:

- `libgcc_s_seh-1.dll`
- `libstdc++-6.dll`
- `libwinpthread-1.dll`

Python 3.8+ does not search `PATH` for extension module dependencies. Either
add the directory before importing hola-graph:

```python
import os
os.add_dll_directory(r"C:\msys64\ucrt64\bin")
```

or copy the three DLLs next to the installed `_core*.pyd`. `*.dll` is ignored
by git. The extension location can be checked with:

```python
import hola_graph._core
print(hola_graph._core.__file__)
```

## What the aksem branch provides

- C++17-compatible sources, and only the libraries hola-graph links are
  built (`dialect`, `topology`, `cola`, `avoid`, `vpsc`); `libproject` is no
  longer part of the build.
- `libdialect/io.cpp` tolerates CRLF line endings and no longer hides TGLF
  stream reads or state updates inside `COLA_ASSERT`, which Release builds
  compile out.
- `libdialect/faces.cpp` seeds the external-face maximum with
  `std::numeric_limits<double>::lowest()` instead of `min()`, so cyclic
  layouts whose nodes all have x <= 0 do not abort.
- `doHOLAComponents()` in `libdialect/hola.cpp` and `NodeEdgeLookupGuard` in
  `doHOLA`, used for disconnected graphs and node-edge restoration.
- `placeNewNode()` in `libdialect/nodeplacement.cpp` for local incremental
  node placement.
- `libdialect/CMakeLists.txt` keeps the shared `cola` include root and the
  `include` install destination, so `libdialect/io.h` does not shadow the
  system `<io.h>` under MinGW.
- Static libavoid consumers must define `LIBAVOID_NO_DLL`;
  `src/CMakeLists.txt` sets it privately for `_core`.

## Scope and limitations

- Local source builds are supported for MSVC x64 and MinGW UCRT64.
- Windows wheel builds and tests, and Windows source CI, are enabled for
  x86_64 on `windows-latest`.
- Verified with:
  - Visual Studio Build Tools 2026 (MSVC 14.52) + Python 3.11: `142 passed`.
