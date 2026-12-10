mkdir build -p
cd build

# Source tarball has no .git. NETGEN_VERSION_GIT stamps the configure-time files
# (version.py, config.py, egg-info, NetgenConfig.cmake); version.txt stamps the
# build-time netgen_version.hpp compiled into the libraries (else it says 6.2.0).
: "${PKG_VERSION:?PKG_VERSION must be set}"
NETGEN_VERSION_GIT="v${PKG_VERSION}-0"
echo "${NETGEN_VERSION_GIT}" > "${SRC_DIR}/version.txt"

# Install dirs relative to CMAKE_INSTALL_PREFIX, so NetgenConfig.cmake and
# netgen.config resolve them without doubling the prefix.
SP_DIR_REL="${SP_DIR#"${PREFIX}"/}"

if [[ "$(uname -s)" == "Darwin" ]]; then
  _RPATH_EXTRA=(
    -D "CMAKE_INSTALL_RPATH=${PREFIX}/lib"
    -D CMAKE_INSTALL_RPATH_USE_LINK_PATH=ON
    -D CMAKE_BUILD_WITH_INSTALL_RPATH=ON
    -D CMAKE_MACOSX_RPATH=ON
  )
else
  _RPATH_EXTRA=(
    -D "CMAKE_INSTALL_RPATH=${PREFIX}/lib"
    -D CMAKE_INSTALL_RPATH_USE_LINK_PATH=ON
  )
fi

# MPI variants: direct mode (no run-time wrapper), the MPI of the variant
if [[ "${NG_MPI:-nompi}" == "nompi" ]]; then
  _MPI_ARGS=(-D USE_MPI=OFF)
else
  _MPI_ARGS=(-D USE_MPI=ON -D USE_MPI_WRAPPER=OFF)
  if [[ "${CONDA_BUILD_CROSS_COMPILATION:-}" == "1" && "${NG_MPI}" == "openmpi" ]]; then
    export OPAL_PREFIX="${PREFIX}"
  fi
fi

# USE_NATIVE_ARCH=OFF and an empty NG_COMPILE_FLAGS keep the baseline SIMD
# width, which ngsolve must share with netgen.
cmake -G "Ninja" \
      -D CMAKE_BUILD_TYPE=Release \
      -D NETGEN_VERSION_GIT="${NETGEN_VERSION_GIT}" \
      -D CMAKE_INSTALL_PREFIX="$PREFIX" \
      -D CMAKE_PREFIX_PATH="$PREFIX" \
      -D NG_INSTALL_DIR_INCLUDE=include/netgen \
      -D NG_INSTALL_DIR_PYTHON="${SP_DIR_REL}" \
      -D NG_INSTALL_DIR_BIN=bin \
      -D NG_INSTALL_DIR_LIB=lib \
      -D NG_INSTALL_DIR_CMAKE=lib/cmake/netgen \
      -D NG_INSTALL_DIR_RES=share \
      -D USE_NATIVE_ARCH=OFF \
      -D NG_COMPILE_FLAGS="" \
      -D PREFER_SYSTEM_PYBIND11=ON \
      -D USE_OCC=ON \
      -D USE_PYTHON=ON \
      -D USE_GUI=OFF \
      -D USE_SUPERBUILD=OFF \
      -D BUILD_FOR_CONDA=ON \
      -D Python3_ROOT_DIR="$PREFIX" \
      "${_MPI_ARGS[@]}" \
      "${_RPATH_EXTRA[@]}" \
      ${CMAKE_PLATFORM_FLAGS[@]} \
      ..

ninja install -v
