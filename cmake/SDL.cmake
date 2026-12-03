if(NINTENDO_SWITCH)
    # devkitPro has SDL2 only (switch-sdl2): sdl3on2 offers the SDL3 API on it,
    # as in new-coke's Strikers port.
    mscharged_prepare_dependency(sdl3on2 MSCHARGED_SDL3ON2_PREPARED)
    function(mscharged_add_sdl)
        set(NX ON)
        set(portlibs "$ENV{DEVKITPRO}/portlibs/switch/lib")
        if(NINTENDO_SWITCH2)
            set(MSCHARGED_SWITCH2_SDL2_PREFIX "${CMAKE_SOURCE_DIR}/build/switch2-deps/prefix-audout" CACHE PATH
                "Install prefix of the Switch 2 SDL2 audout library (tools/switch/build-switch2-sdl2.sh)")
            if(NOT EXISTS "${MSCHARGED_SWITCH2_SDL2_PREFIX}/lib/libSDL2.a")
                message(FATAL_ERROR "Switch 2 SDL2 audout is missing: run tools/switch/build-switch2-sdl2.sh or set MSCHARGED_SWITCH2_SDL2_PREFIX")
            endif()
            set(SDL2_LIBRARIES "${MSCHARGED_SWITCH2_SDL2_PREFIX}/lib/libSDL2.a" nx stdc++ m)
        elseif(MSCHARGED_SWITCH_DEKO3D)
            # Stub out libSDL2's unused EGL video driver so switch-mesa (libEGL,
            # libGLESv2, libglapi) is never linked alongside vendored uam.
            add_library(charged_switch_egl_stub STATIC "${CMAKE_SOURCE_DIR}/src/platform/switch/egl_stub.c")
            set(SDL2_LIBRARIES "${portlibs}/libSDL2.a" charged_switch_egl_stub nx stdc++ m)
        else()
            # SDL2's own link order.
            set(SDL2_LIBRARIES "${portlibs}/libSDL2.a" "${portlibs}/libEGL.a" "${portlibs}/libglapi.a"
                "${portlibs}/libdrm_nouveau.a" "${portlibs}/libGLESv2.a" nx stdc++ m)
        endif()
        add_subdirectory("${MSCHARGED_SDL3ON2_PREPARED}" "${CMAKE_CURRENT_BINARY_DIR}/extern/sdl3on2" EXCLUDE_FROM_ALL)
        if(NINTENDO_SWITCH2)
            target_include_directories(sdl3on2 SYSTEM BEFORE PRIVATE "${MSCHARGED_SWITCH2_SDL2_PREFIX}/include")
        endif()
    endfunction()
    mscharged_add_sdl()
    add_dependencies(sdl3on2 verify_prepared)
    add_library(SDL3::SDL3-static ALIAS sdl3on2)
    add_library(SDL3::SDL3 ALIAS sdl3on2)
    return()
endif()

mscharged_prepare_dependency(sdl MSCHARGED_SDL_PREPARED)

function(mscharged_add_sdl)
    # This SDL pin deliberately adds extra escapes for legacy macro evaluation.
    # Keep that behavior scoped to SDL when CMake 4.4+ adds CMP0219.
    if(POLICY CMP0219)
        set(CMAKE_POLICY_DEFAULT_CMP0219 OLD)
    endif()
    set(SDL_SHARED OFF)
    set(SDL_STATIC ON)
    set(SDL_TEST_LIBRARY OFF)
    set(SDL_TESTS OFF)
    set(SDL_EXAMPLES OFF)
    set(SDL_INSTALL OFF)
    add_subdirectory("${MSCHARGED_SDL_PREPARED}" "${CMAKE_CURRENT_BINARY_DIR}/extern/sdl" EXCLUDE_FROM_ALL)
endfunction()
mscharged_add_sdl()
add_dependencies(SDL3-static verify_prepared)
