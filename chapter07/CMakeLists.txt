cmake_minimum_required(VERSION 3.20)

project(chapter07 LANGUAGES C CXX CUDA)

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

# cuda 12+ deprecates texture2d, heat_2d.cu and heat.cu need to be updated.
# ref1. https://github.com/NVIDIA/cuda-samples/blob/master/Samples/0_Introduction/simpleTexture/simpleTexture.cu
# ref2. https://github.com/NVIDIA/cuda-samples/blob/master/Samples/0_Introduction/simplePitchLinearTexture/simplePitchLinearTexture.cu
#add_executable(heat_2d heat_2d.cu)
#add_executable(heat heat.cu)
add_executable(heat_12_cpu_ani heat_12.cu)
add_executable(heat_2d_12 heat_2d_12.cu)

#target_compile_options(heat_2d PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
#target_link_libraries( OpenGL::GL GLUT::GLUT m)
#target_compile_features(heat_2d PRIVATE cxx_std_17 cuda_std_17)
#set_target_properties(heat_2d PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

#target_compile_options(heat PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
#target_link_libraries( OpenGL::GL GLUT::GLUT m)
#target_compile_features(heat PRIVATE cxx_std_17 cuda_std_17)
#set_target_properties(heat PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(heat_12_cpu_ani PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_link_libraries(heat_12_cpu_ani OpenGL::GL GLUT::GLUT m)
target_compile_features(heat_12_cpu_ani PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(heat_12_cpu_ani PROPERTIES CUDA_SEPARABLE_COMPILATION ON)

target_compile_options(heat_2d_12 PRIVATE $<$<COMPILE_LANGUAGE:CUDA>:--extended-lambda>)
target_link_libraries(heat_2d_12 OpenGL::GL GLUT::GLUT m)
target_compile_features(heat_2d_12 PRIVATE cxx_std_17 cuda_std_17)
set_target_properties(heat_2d_12 PROPERTIES CUDA_SEPARABLE_COMPILATION ON)
