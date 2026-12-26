cmake_minimum_required(VERSION 3.10)

option(USE_SYSTEM_ASSIMP "Use system assimp" OFF)

# glfw
add_subdirectory("glfw")

# glm
set(glm_dir "glm")
add_library(glm INTERFACE)
target_include_directories(glm INTERFACE "${glm_dir}")

# glad
set(glad_dir "glad")
add_library(glad STATIC "${glad_dir}/src/glad.c")
target_include_directories(glad PUBLIC "${glad_dir}/include")

# assimp
if(USE_SYSTEM_ASSIMP)
    find_package(assimp REQUIRED)
    add_library(assimp INTERFACE)
    target_include_directories(assimp INTERFACE "${ASSIMP_INCLUDE_DIRS}")
    target_link_libraries(assimp INTERFACE "${ASSIMP_LIBRARY_DIRS}/${ASSIMP_LIBRARIES}")
else()
    set(ASSIMP_BUILD_ZLIB ON)
    add_subdirectory(assimp)
    if(MSVC)
        target_compile_options(assimp PRIVATE "/WX-")
    endif()
endif()

# gli
add_library(gli INTERFACE)
target_include_directories(gli INTERFACE gli)

# SOIL2
macro(install)
endmacro()
add_subdirectory(SOIL2)
macro(install)
    _install(${ARGV})
endmacro()

# imgui
set(imgui_dir "imgui")
set(imgui_srcs 
    "${imgui_dir}/imgui_demo.cpp"
    "${imgui_dir}/imgui_draw.cpp"
    "${imgui_dir}/imgui_tables.cpp"
    "${imgui_dir}/imgui_widgets.cpp"
    "${imgui_dir}/imgui.cpp"
    "${imgui_dir}/backends/imgui_impl_glfw.cpp"
    "${imgui_dir}/backends/imgui_impl_opengl3.cpp"
)
add_library(imgui STATIC "${imgui_srcs}")
target_link_libraries(imgui glfw)
target_include_directories(imgui PUBLIC "${imgui_dir}")

# PhysX 5
if(PHYSX5)
    add_library(physx5 INTERFACE)
    target_include_directories(physx5 INTERFACE "${PHYSX5}/physx/include")
    string(TOLOWER "${CMAKE_BUILD_TYPE}" build_type)
    target_link_directories(physx5 INTERFACE "${PHYSX5}/physx/bin/${PHYSX5_PLATFORM}/${build_type}")
    target_link_libraries(
        physx5 INTERFACE
        PhysXExtensions_static_64
        PhysX_64
        PhysXPvdSDK_static_64
        PhysXCommon_64
        PhysXFoundation_64
        PhysXCooking_64
        PhysXCharacterKinematic_static_64
    )
    message("PhysX 5 is enabled")
else()
    message("PhysX 5 is not enabled")
endif()

# Mesh Optimizer
add_subdirectory(meshoptimizer)

# fmt
add_subdirectory(fmt)

# argparse
add_subdirectory(argparse)