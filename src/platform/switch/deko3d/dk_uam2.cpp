#include "uam_api.h"

#include <uam2rt.h>

#include <memory>

extern "C" void* __aarch64_read_tp(void);

namespace uam {
namespace {

// NAK's Rust code reads the hardware thread pointer. Libounce normally
// keeps its thread pointer in software, so set it only while inside UAM2.
class CompilerThreadPointer {
  public:
    CompilerThreadPointer() {
        asm volatile("mrs %0, tpidr_el0" : "=r"(m_previous));
        asm volatile("msr tpidr_el0, %0" : : "r"(__aarch64_read_tp()) : "memory");
    }

    ~CompilerThreadPointer() {
        asm volatile("msr tpidr_el0, %0" : : "r"(m_previous) : "memory");
    }

  private:
    uintptr_t m_previous;
};

}  // namespace

void init(bool) {
    // UAM2 initializes on the first compile, which also reports any failure.
}

void shutdown() {
    // The SDK keeps its compiler state for the process lifetime.
}

Result compile(Stage stage, const char* glsl) {
    size_t size = 0;
    char* log = nullptr;
    void* image = nullptr;
    {
        const CompilerThreadPointer threadPointer;
        image = uam2rtCompileGlsl(glsl, static_cast<int>(stage), &size, &log, nullptr);
    }
    const std::unique_ptr<void, decltype(&uam2rtFree)> imageOwner(image, uam2rtFree);
    const std::unique_ptr<void, decltype(&uam2rtFree)> logOwner(log, uam2rtFree);
    Result result;
    if (log) result.log = log;
    if (image && size) {
        const auto* bytes = static_cast<const uint8_t*>(image);
        result.dksh.assign(bytes, bytes + size);
        result.ok = true;
    }
    return result;
}

}  // namespace uam
