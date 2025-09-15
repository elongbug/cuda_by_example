cmake_minimum_required(VERSION 3.20)

project(appendix_a LANGUAGES C CXX CUDA)

find_package(CUDAToolkit REQUIRED)

set(CMAKE_POSITION_INDEPENDENT_CODE ON)

set(CMAKE_CUDA_ARCHITECTURES 50 52 60 61 70 72 75 80 86 87 89 90 100 101 120)
set(CMAKE_CUDA_FLAGS "${CMAKE_CUDA_FLAGS} -Wno-deprecated-gpu-targets")
if(CMAKE_BUILD_TYPE STREQUAL "Debug")
    # set(CMAKE_CUDA_FLAGS "${CMAKE_CUDA_FLAGS} -G")  # enable cuda-gdb (expensive)
endif()

# Include directories and libraries
include_directories(../common)

# Source file
# Add target
add_executable(dot_lock dot.cu)
add_executable(hashtable_cpu hashtable_cpu.cu)
add_executable(hashtable_gpu hashtable_gpu.cu )

target_compile_options(dot_lock PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(dot_lock PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(dot_lock PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(hashtable_cpu PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(hashtable_cpu PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(hashtable_cpu PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(hashtable_gpu PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(hashtable_gpu PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(hashtable_gpu PROPERTIES CUDA_SEPARABLE_COMPILATION ON)
