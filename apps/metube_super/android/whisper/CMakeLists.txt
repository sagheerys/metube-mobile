# The phone's speech engine: whisper.cpp and its JNI wrapper in one shared
# library. Not part of the Gradle build: built by hand, and the libraries
# are kept under app/src/main/jniLibs (see README.md for why and how).
cmake_minimum_required(VERSION 3.22)
project(mt_whisper CXX C)

# The whisper.cpp checkout, at the commit named in README.md.
set(WHISPER_SOURCE "" CACHE PATH "whisper.cpp source folder")
# The file name the variant is built under (libNAME.so).
set(MT_WHISPER_NAME "mt_whisper" CACHE STRING "library name")

set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
set(WHISPER_BUILD_TESTS OFF CACHE BOOL "" FORCE)
set(WHISPER_BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
set(WHISPER_BUILD_SERVER OFF CACHE BOOL "" FORCE)
set(GGML_OPENMP OFF CACHE BOOL "" FORCE)
set(GGML_NATIVE OFF CACHE BOOL "" FORCE)
add_subdirectory(${WHISPER_SOURCE} whisper EXCLUDE_FROM_ALL)

add_library(${MT_WHISPER_NAME} SHARED mt_whisper.cpp)
target_link_libraries(${MT_WHISPER_NAME} PRIVATE whisper)
# Only the JNI entry points are exported; the rest is folded away.
set_target_properties(${MT_WHISPER_NAME} PROPERTIES
  CXX_VISIBILITY_PRESET hidden
  LINK_FLAGS "-Wl,--gc-sections -Wl,--exclude-libs,ALL -Wl,-z,max-page-size=16384")
