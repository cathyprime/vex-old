module;
#include <GLFW/glfw3.h>
#include <exception>
#include <print>
#include <concepts>
export module vex.fatal;

template<typename T>
concept Testable = requires(T t) {
    { static_cast<bool>(t) } -> std::convertible_to<bool>;
};

export namespace vex::fatal {
    void init();
    void die(const char *message = nullptr);

    template<Testable T>
    T assert_true(T thing, const char *message = nullptr);

    template<Testable T>
    T assert_false(T thing, const char *message = nullptr);
}

void vex::fatal::init()
{
    std::set_terminate([] {
        const char *description;
        int code = glfwGetError(&description);

        if (code != GLFW_NO_ERROR)
            std::println("{}", description);

        std::abort();
    });
}

template<Testable T>
T vex::fatal::assert_false(T thing, const char *message)
{
    if (static_cast<bool>(thing)) {
        if (message) std::println("assertion failed: {}", message);
        vex::fatal::die();
    }
    return thing;
}

template<Testable T>
T vex::fatal::assert_true(T thing, const char *message)
{
    if (!static_cast<bool>(thing)) {
        if (message) std::println("assertion failed: {}", message);
        vex::fatal::die();
    }
    return thing;
}

void vex::fatal::die(const char *message)
{
    if (message) std::println("terminating: {}", message);
    glfwTerminate();
    std::terminate();
}
