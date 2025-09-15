cmake_minimum_required(VERSION 3.20)

project(chapter04 LANGUAGES C CXX CUDA)

find_package(CUDAToolkit REQUIRED)
find_package(OpenGL REQUIRED)
find_package(GLUT REQUIRED)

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
add_executable(add_loop_cpu add_loop_cpu.cu)
add_executable(add_loop_gpu add_loop_gpu.cu)
add_executable(add_loop_long add_loop_long.cu)
add_executable(julia_cpu julia_cpu.cu)
add_executable(julia_gpu julia_gpu.cu)

target_compile_options(add_loop_cpu PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(add_loop_cpu PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(add_loop_cpu PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(add_loop_gpu PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(add_loop_gpu PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(add_loop_gpu PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(add_loop_long PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(add_loop_long PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(add_loop_long PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(julia_cpu PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_link_libraries(julia_cpu OpenGL::GL GLUT::GLUT m)
target_compile_features(julia_cpu PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(julia_cpu PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(julia_gpu PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_link_libraries(julia_gpu OpenGL::GL GLUT::GLUT m)
target_compile_features(julia_gpu PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(julia_gpu PROPERTIES CUDA_SEPARABLE_COMPILATION ON)
