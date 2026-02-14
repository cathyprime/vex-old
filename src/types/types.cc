module;
#include <string>
#include <limits>
#include <variant>
#include <cstdint>
#include <cstddef>
#include <GLFW/glfw3.h>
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

#define quick_op_unary(op, T) constexpr T operator op (T value) \
{ \
    using under = std::underlying_type_t<T>; \
    return static_cast<T>(~static_cast<under>(value)); \
}

#define quick_op(op, T) constexpr T operator op (T lhs, T rhs) \
{ \
    using under = std::underlying_type_t<T>; \
    return static_cast<T>(static_cast<under>(lhs) op static_cast<under>(rhs)); \
}

#define quick_assign(op, part, T) constexpr T &operator op (T &lhs, T rhs) \
{ \
    lhs = lhs part rhs; \
    return lhs; \
}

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

    enum class KeyMod : s32 {
        None  = 0,
        Shift = GLFW_MOD_SHIFT,
        Ctrl  = GLFW_MOD_CONTROL,
        Alt   = GLFW_MOD_ALT,
        Super = GLFW_MOD_SUPER,
        AltGr = GLFW_MOD_SUPER << 4,
    };

    quick_op(|, KeyMod)
    quick_op(&, KeyMod)
    quick_op(^, KeyMod)
    quick_op_unary(~, KeyMod)
    quick_assign(|=, |, KeyMod)
    quick_assign(&=, &, KeyMod)
    quick_assign(^=, ^, KeyMod)

    constexpr bool has(vex::KeyMod mods, vex::KeyMod flag)
    {
        using under = std::underlying_type_t<vex::KeyMod>;
        return (static_cast<under>(mods) & static_cast<under>(flag)) != 0;
    }
}
