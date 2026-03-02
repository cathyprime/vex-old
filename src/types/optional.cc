export module vex.optional;

import vex.base;
import vex.fatal;

export namespace vex {

    template<typename T, T Sentinel>
    class Optional {
        T value;

    public:
        constexpr explicit Optional() noexcept : value(Sentinel) {}
        constexpr Optional(T v) noexcept : value(v) {}

        constexpr bool has_value() const { return static_cast<bool>(*this); }
        T value_unchecked() const noexcept
        {
            vex::fatal::assert_true(has_value(), "Accessing invalid Optional value!");
            return value;
        }

        constexpr operator bool () const { return value != Sentinel; }
        Optional &operator=(T v) noexcept { value = v; return *this; }
        T operator *() const noexcept { return value_unchecked(); }
    };

}
