cmake_minimum_required(VERSION 3.20)

project(chapter05 LANGUAGES C CXX CUDA)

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
add_executable(add_loop_blocks add_loop_blocks.cu)
add_executable(add_loop_long_blocks add_loop_long_blocks.cu)
add_executable(dot dot.cu)
add_executable(ripple_cpu_ani ripple.cu)
add_executable(shared_bitmap shared_bitmap.cu)

target_compile_options(add_loop_blocks PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(add_loop_blocks PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(add_loop_blocks PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(add_loop_long_blocks PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(add_loop_long_blocks PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(add_loop_long_blocks PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(dot PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_compile_features(dot PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(dot PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(ripple_cpu_ani PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_link_libraries(ripple_cpu_ani OpenGL::GL GLUT::GLUT m)
target_compile_features(ripple_cpu_ani PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(ripple_cpu_ani PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(shared_bitmap PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_link_libraries(shared_bitmap OpenGL::GL GLUT::GLUT m)
target_compile_features(shared_bitmap PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(shared_bitmap PROPERTIES CUDA_SEPARABLE_COMPILATION ON)
