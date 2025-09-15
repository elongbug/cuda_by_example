cmake_minimum_required(VERSION 3.20)

project(chapter10 LANGUAGES C CXX CUDA)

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
add_executable(basic_double_stream_correct basic_double_stream_correct.cu)
add_executable(basic_double_stream basic_double_stream.cu)
add_executable(basic_single_stream basic_single_stream.cu)
add_executable(copy_timed copy_timed.cu)

target_compile_options(basic_double_stream_correct PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(basic_double_stream_correct PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(basic_double_stream_correct PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(basic_double_stream PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(basic_double_stream PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(basic_double_stream PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(basic_single_stream PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(basic_single_stream PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(basic_single_stream PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(copy_timed PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(copy_timed PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(copy_timed PROPERTIES CUDA_SEPARABLE_COMPILATION ON)
