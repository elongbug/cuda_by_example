cmake_minimum_required(VERSION 3.20)

project(chapter06 LANGUAGES C CXX CUDA)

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
add_executable(ray ray.cu)
add_executable(ray_noconst ray_noconst.cu)

target_compile_options(ray PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_link_libraries(ray OpenGL::GL GLUT::GLUT m)
target_compile_features(ray PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(ray PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(ray_noconst PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_link_libraries(ray_noconst OpenGL::GL GLUT::GLUT m)
target_compile_features(ray_noconst PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(ray_noconst PROPERTIES CUDA_SEPARABLE_COMPILATION ON)
