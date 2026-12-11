include_guard(GLOBAL)

# Nintendo Switch homebrew, built like new-coke's Strikers port: devkitPro's
# devkitA64 and libnx (cmake/toolchains/NintendoSwitch.cmake), the SDL3 API
# through sdl3on2 on devkitPro's SDL2 (cmake/SDL.cmake), Dawn's Vulkan backend
# on the NVK driver linked in (tools/switch/build-nvk.sh), and the game modules
# as static images (cmake/StaticGameImages.cmake). The program starts the game
# directly, without the launcher (cmake/SwitchProgram.cmake).
if(NOT MSCHARGED_BUILD_ORIGINAL_FRONTEND_DIAGNOSTIC OR MSCHARGED_BUILD_LAUNCHER OR BUILD_TESTING
        OR MSCHARGED_BUILD_GAME_STARTUP OR MSCHARGED_BUILD_SCENE_PREVIEW)
    message(FATAL_ERROR "The Switch build is the game alone: use the switch preset")
endif()
# Horizon has no dynamic loading: the game modules are always static images.
set(MSCHARGED_STATIC_GAME ON CACHE BOOL
    "Link the game modules into the program instead of loading them (no dynamic loading)" FORCE)
# GNU ld links whole archives as on Linux; devkitPro's platform does not say so.
set(CMAKE_LINK_LIBRARY_USING_WHOLE_ARCHIVE "LINKER:--push-state,--whole-archive" "<LINK_ITEM>"
    "LINKER:--pop-state")
set(CMAKE_LINK_LIBRARY_USING_WHOLE_ARCHIVE_SUPPORTED TRUE)
# As CMake's own rule: once per link, though Aurora's archives need each other.
set(CMAKE_LINK_LIBRARY_WHOLE_ARCHIVE_ATTRIBUTES LIBRARY_TYPE=STATIC DEDUPLICATION=YES OVERRIDE=DEFAULT)
# No dynamic loading, so no libdl (CMake's generic platform names it).
set(CMAKE_DL_LIBS "")
# devkitPro's platform makes every module an archive, as it has no shared
# libraries; the game modules must stay linked targets to become images.
set_property(GLOBAL PROPERTY TARGET_SUPPORTS_SHARED_LIBS TRUE)

if(NINTENDO_SWITCH2)
    set(_nvk_default "${CMAKE_SOURCE_DIR}/build/nvk-switch2")
    set(_deko3d_default OFF)
    set(_drako3d_default ON)
else()
    set(_nvk_default "${CMAKE_SOURCE_DIR}/build/nvk-switch")
    set(_deko3d_default ON)
    set(_drako3d_default OFF)
endif()
option(MSCHARGED_SWITCH_DEKO3D "Build with the native Deko3D backend" ${_deko3d_default})
option(MSCHARGED_SWITCH_DRAKO3D "Build with the native Drako3D backend" ${_drako3d_default})
if(NINTENDO_SWITCH2 AND MSCHARGED_SWITCH_DEKO3D)
    message(FATAL_ERROR "Deko3D targets Switch 1. Set MSCHARGED_SWITCH_DEKO3D=OFF for Switch 2.")
elseif(NOT NINTENDO_SWITCH2 AND MSCHARGED_SWITCH_DRAKO3D)
    message(FATAL_ERROR "The Drako3D build targets Switch 2. Use the switch2 preset.")
endif()

set(MSCHARGED_SWITCH_NATIVE_GRAPHICS OFF)
if(MSCHARGED_SWITCH_DRAKO3D)
    set(MSCHARGED_SWITCH_NATIVE_GRAPHICS ON)
    set(MSCHARGED_SWITCH_DRAKO3D_INCLUDE_DIR "$ENV{DEVKITPRO}/portlibs/switch2/include" CACHE PATH
        "Directory containing the Drako3D header")
    set(MSCHARGED_SWITCH_DRAKO3D_LIBRARY "$ENV{DEVKITPRO}/portlibs/switch2/lib/libdrako3d.a" CACHE FILEPATH
        "Drako3D archive built for Ampere")
    set(MSCHARGED_SWITCH_UAM2_DIR "$ENV{DEVKITPRO}/portlibs/switch2" CACHE PATH
        "Switch 2 SDK prefix containing the UAM2 runtime")
    if(NOT EXISTS "${MSCHARGED_SWITCH_DRAKO3D_INCLUDE_DIR}/drako3d.h"
            OR NOT EXISTS "${MSCHARGED_SWITCH_DRAKO3D_LIBRARY}")
        message(FATAL_ERROR "Set MSCHARGED_SWITCH_DRAKO3D_INCLUDE_DIR and MSCHARGED_SWITCH_DRAKO3D_LIBRARY to the Ampere Drako3D build.")
    endif()
    if(NOT EXISTS "${MSCHARGED_SWITCH_UAM2_DIR}/include/uam2rt.h"
            OR NOT EXISTS "${MSCHARGED_SWITCH_UAM2_DIR}/lib/libuam2rt.a")
        message(FATAL_ERROR "Set MSCHARGED_SWITCH_UAM2_DIR to a Switch 2 SDK prefix with libuam2rt.a and uam2rt.h.")
    endif()
    add_library(charged_switch_native_graphics STATIC IMPORTED GLOBAL)
    set_target_properties(charged_switch_native_graphics PROPERTIES
        IMPORTED_LOCATION "${MSCHARGED_SWITCH_DRAKO3D_LIBRARY}"
        INTERFACE_INCLUDE_DIRECTORIES "${MSCHARGED_SWITCH_DRAKO3D_INCLUDE_DIR}")
    add_library(charged_switch_uam2 STATIC IMPORTED GLOBAL)
    set_target_properties(charged_switch_uam2 PROPERTIES
        IMPORTED_LOCATION "${MSCHARGED_SWITCH_UAM2_DIR}/lib/libuam2rt.a"
        INTERFACE_INCLUDE_DIRECTORIES "${MSCHARGED_SWITCH_UAM2_DIR}/include"
        INTERFACE_LINK_LIBRARIES "zstd::libzstd;z;stdc++;m")
elseif(MSCHARGED_SWITCH_DEKO3D)
    set(MSCHARGED_SWITCH_NATIVE_GRAPHICS ON)
    set(_dk_libnx "$ENV{DEVKITPRO}/libnx")
    if(NOT EXISTS "${_dk_libnx}/lib/libdeko3d.a")
        message(FATAL_ERROR "No libdeko3d.a in ${_dk_libnx}/lib")
    endif()
    add_library(charged_switch_native_graphics STATIC IMPORTED GLOBAL)
    set_target_properties(charged_switch_native_graphics PROPERTIES
        IMPORTED_LOCATION "${_dk_libnx}/lib/libdeko3d.a"
        INTERFACE_INCLUDE_DIRECTORIES "${_dk_libnx}/include")
else()
    set(MSCHARGED_SWITCH_NVK_DIR "${_nvk_default}" CACHE PATH "NVK Vulkan SDK for the selected Switch model")
    if(NOT EXISTS "${MSCHARGED_SWITCH_NVK_DIR}/lib/libvulkan.a")
        message(FATAL_ERROR "No Vulkan archive in ${MSCHARGED_SWITCH_NVK_DIR}; set MSCHARGED_SWITCH_NVK_DIR to the target's NVK SDK")
    endif()
    add_library(charged_switch_vulkan STATIC IMPORTED GLOBAL)
    set_target_properties(charged_switch_vulkan PROPERTIES
        IMPORTED_LOCATION "${MSCHARGED_SWITCH_NVK_DIR}/lib/libvulkan.a")
    if(NINTENDO_SWITCH2)
        # The Switch 2 SDK's libvulkan.a is a GNU ld script that names the Mesa archive.
        target_link_directories(charged_switch_vulkan INTERFACE "${MSCHARGED_SWITCH_NVK_DIR}/lib")
    endif()
endif()

# The Wii disc reader in place of nod, whose Rust has no standard library here.
include(cmake/WiiDisc.cmake)
add_library(nod::nod ALIAS charged_wii_disc)
