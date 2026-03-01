module;
#include <cstddef>
#include <concepts>
export module vex.allocator;

import vex.base;

export namespace vex::mem {
    template<typename A>
    concept Allocator = requires(A a, usize count, void *ptr)
    {
        { a.template allocate<int>() } -> std::same_as<int*>;
        { a.template allocate<int>(count) } -> std::same_as<int*>;
        // { a.deallocate(ptr) } -> std::same_as<void>;
    };

}
