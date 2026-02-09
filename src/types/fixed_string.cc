module;
#include <cstring>
#include <algorithm>
export module vex.fixed_string;

import vex.types;

export namespace vex {
    template <usize Cap>
    class Fixed_String {
        char buf[Cap];
        usize len = 0;

    public:
        Fixed_String() = default;

        Fixed_String(const char *s)
        {
            append(s);
        }

        Fixed_String(const Fixed_String &other)
        {
            append(other.data(), other.size());
        }

        Fixed_String &append(const char *s)
        {
            append(s, std::strlen(s));
            return *this;
        }

        Fixed_String &append(const char *s, usize s_len)
        {
            usize copy_len = std::min(s_len, Cap - len);
            std::memcpy(buf + len, s, copy_len);
            len += copy_len;
            return *this;
        }

        Fixed_String &append(const Fixed_String &other)
        {
            append(other.data(), other.size());
            return *this;
        }

        constexpr Fixed_String &push(char c)
        {
            if (len < Cap) {
                buf[len++] = c;
            }
            return *this;
        }

        constexpr Fixed_String &push(const char *c)
        {
            while (*c) {
                if (len < Cap) {
                    buf[len++] = *c;
                }
                c++;
            }
            return *this;
        }

        Fixed_String &operator+=(const char *s)
        {
            append(s);
            return *this;
        }

        Fixed_String &operator+=(const Fixed_String &other)
        {
            append(other);
            return *this;
        }

        friend Fixed_String operator+(const Fixed_String &lhs, const Fixed_String &rhs)
        {
            Fixed_String result(lhs);
            result.append(rhs);
            return result;
        }

        constexpr const char *data() const { return buf; }
        constexpr char *data_mut() { return buf; }
        constexpr usize size() const { return len; }
        constexpr usize &size_mut() { return len; }

        constexpr void clear() { len = 0; }

        const char *cstr()
        {
            if (len < Cap) {
                buf[len] = '\0';
            } else {
                buf[Cap - 1] = '\0';
            }
            return buf;
        }

        char &operator[](usize i) { return buf[i]; }
        const char &operator[](usize i) const { return buf[i]; }
    };
}
