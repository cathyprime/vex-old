module;
#include <string>
#include <limits>
#include <variant>
#include <GLFW/glfw3.h>
export module vex.types;
export import vex.base;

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
