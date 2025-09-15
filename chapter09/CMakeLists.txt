cmake_minimum_required(VERSION 3.20)

project(chapter09 LANGUAGES C CXX CUDA)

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
add_executable(hist_cpu hist_cpu.cu)
add_executable(hist_gpu_gmem_atomics hist_gpu_gmem_atomics.cu)
add_executable(hist_gpu_shmem_atomics hist_gpu_shmem_atomics.cu)

target_compile_options(hist_cpu PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(hist_cpu PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(hist_cpu PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(hist_gpu_gmem_atomics PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(hist_gpu_gmem_atomics PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(hist_gpu_gmem_atomics PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(hist_gpu_shmem_atomics PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(hist_gpu_shmem_atomics PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(hist_gpu_shmem_atomics PROPERTIES CUDA_SEPARABLE_COMPILATION ON)
