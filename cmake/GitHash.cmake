if(RUN_GIT_HASH_SCRIPT)
    macro(log_version)
        message("${PROJECT_NAME} Version: v${PROJECT_VERSION}-${GIT_HASH}")
    endmacro()

    execute_process(
        COMMAND git rev-parse HEAD
        WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}
        OUTPUT_VARIABLE GIT_HASH
        OUTPUT_STRIP_TRAILING_WHITESPACE
    )

    set(CONTENT "#define ${VERSION_DEFINE_NAME} \"v${PROJECT_VERSION}-${GIT_HASH}\"\n")

    if(EXISTS ${OUTPUT_FILE})
        file(READ ${OUTPUT_FILE} OLD_CONTENT)
        if(NOT "${CONTENT}" STREQUAL "${OLD_CONTENT}")
            file(WRITE ${OUTPUT_FILE} "${CONTENT}")
            log_version()
        endif()
    else()
        file(WRITE ${OUTPUT_FILE} "${CONTENT}")
        log_version()
    endif()
else()
    add_custom_target(git_hash ALL
        COMMAND ${CMAKE_COMMAND}
            -DRUN_GIT_HASH_SCRIPT=ON
            -DPROJECT_NAME=${PROJECT_NAME}
            -DPROJECT_VERSION=${PROJECT_VERSION}
            -DVERSION_DEFINE_NAME=${VERSION_DEFINE_NAME}
            -DOUTPUT_FILE=${CMAKE_BINARY_DIR}/git_version.h
            -P ${CMAKE_CURRENT_LIST_FILE}
        BYPRODUCTS ${CMAKE_BINARY_DIR}/git_version.h
        WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}
        COMMENT "Checking git hash"
        VERBATIM
    )
endif()
