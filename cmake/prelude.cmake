set(PRELUDE_HEADER "${CMAKE_SOURCE_DIR}/prelude.hh")
set(PRELUDE_COPY "${CMAKE_BINARY_DIR}/include/Prelude")

add_custom_command(
    OUTPUT ${PRELUDE_COPY}
    COMMAND ${CMAKE_COMMAND} -E make_directory ${CMAKE_BINARY_DIR}/include
    COMMAND ${CMAKE_COMMAND} -E copy ${PRELUDE_HEADER} ${PRELUDE_COPY}
    DEPENDS ${PRELUDE_HEADER}
    COMMENT "Setting up Prelude"
    VERBATIM
)

add_library(prelude INTERFACE)
add_custom_target(prelude_copy_gen DEPENDS ${PRELUDE_COPY})
add_dependencies(prelude prelude_copy_gen)
target_include_directories(prelude SYSTEM INTERFACE ${CMAKE_BINARY_DIR}/include)
