module;
#include <string>
#include <limits>
#include <variant>
#include <cstdint>
#include <cstddef>
export module vex.types;

export typedef uint8_t u8;
export typedef uint16_t u16;
export typedef uint32_t u32;
export typedef uint64_t u64;

export typedef int8_t s8;
export typedef int16_t s16;
export typedef int32_t s32;
export typedef int64_t s64;

export typedef size_t usize;
export typedef ptrdiff_t ssize;

export typedef char8_t  char8;
export typedef char16_t char16;
export typedef char32_t char32;

export typedef float f32;
export typedef double f64;

// so they can be switched out later without renaming
export namespace vex {
    using String = std::string;
    template<typename... T>
    using Variant = std::variant<T...>;
    using SV = std::string_view;

    template<class... Fs>
    struct lambda_overload : Fs... {
        using Fs::operator()...;
    };

    template<class... Fs>
    lambda_overload(Fs...) -> lambda_overload<Fs...>;
}
