cmake_minimum_required(VERSION 3.20)

project(chapter03 LANGUAGES C CXX CUDA)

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
add_executable(enum_gpu enum_gpu.cu)
add_executable(hello_world hello_world.cu)
add_executable(set_gpu set_gpu.cu)
add_executable(simple_device_call simple_device_call.cu)
add_executable(simple_kernel simple_kernel.cu)
add_executable(simple_kernel_params simple_kernel_params.cu)

target_compile_options(enum_gpu PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(enum_gpu PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(enum_gpu PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(hello_world PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(hello_world PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(hello_world PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(set_gpu PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(set_gpu PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(set_gpu PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(simple_device_call PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(simple_device_call PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(simple_device_call PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(simple_kernel PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(simple_kernel PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(simple_kernel PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(simple_kernel_params PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(simple_kernel_params PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(simple_kernel_params PROPERTIES CUDA_SEPARABLE_COMPILATION ON)
