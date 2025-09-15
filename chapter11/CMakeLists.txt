cmake_minimum_required(VERSION 3.20)

project(chapter11 LANGUAGES C CXX CUDA)

find_package(CUDAToolkit REQUIRED)

set(CMAKE_POSITION_INDEPENDENT_CODE ON)

set(CMAKE_CUDA_ARCHITECTURES 50 52 60 61 70 72 75 80 86 87 89 90 100 101 120)
set(CMAKE_CUDA_FLAGS "${CMAKE_CUDA_FLAGS} -Wno-deprecated-gpu-targets")
if(CMAKE_BUILD_TYPE STREQUAL "Debug")
    # set(CMAKE_CUDA_FLAGS "${CMAKE_CUDA_FLAGS} -G")  # enable cuda-gdb (expensive)
endif()

# Include directories and libraries
include_directories(../common)
#Source file
#Add target
add_executable(multidevice multidevice.cu)
add_executable(portable portable.cu)
add_executable(time_zero2 time_zero2.cu)

target_compile_options(multidevice PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(multidevice PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(multidevice PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(portable PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(portable PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(portable PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(time_zero2 PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(time_zero2 PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(time_zero2 PROPERTIES CUDA_SEPARABLE_COMPILATION ON)
