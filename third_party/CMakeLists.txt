cmake_minimum_required(VERSION 3.10)
project(third-party)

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
    target_compile_options(assimp PRIVATE "$<$<C_COMPILER_ID:MSVC>:/WX->")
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
add_library(physx5 SHARED IMPORTED GLOBAL)
set_target_properties(physx5 PROPERTIES
    IMPORTED_LOCATION "${PHYSX5}/bin/ovphysx.dll"
    IMPORTED_IMPLIB "${PHYSX5}/lib/ovphysx.lib"
    INTERFACE_INCLUDE_DIRECTORIES "${PHYSX5}/include"
)

# Mesh Optimizer
add_subdirectory(meshoptimizer)

# fmt
add_subdirectory(fmt)