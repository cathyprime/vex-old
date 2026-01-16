function(find_or_fetch PACKAGE_NAME VENDOR_DIR GIT_REPO GIT_TAG)
    if(BUILD_STATIC)
        message(STATUS "BUILD_STATIC enabled, fetching ${PACKAGE_NAME}")
        include(FetchContent)
        set(FETCHCONTENT_QUIET OFF)
        if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/${VENDOR_DIR}/CMakeLists.txt")
            FetchContent_Declare(
                ${PACKAGE_NAME}
                SOURCE_DIR ${CMAKE_CURRENT_SOURCE_DIR}/${VENDOR_DIR}
            )
        else()
            FetchContent_Declare(
                ${PACKAGE_NAME}
                GIT_REPOSITORY ${GIT_REPO}
                GIT_TAG ${GIT_TAG}
                GIT_SHALLOW TRUE
                GIT_PROGRESS TRUE
            )
        endif()
        FetchContent_MakeAvailable(${PACKAGE_NAME})
    else()
        find_package(${PACKAGE_NAME} QUIET)
        if(NOT ${PACKAGE_NAME}_FOUND)
            message(STATUS "${PACKAGE_NAME} not found, using FetchContent")
            include(FetchContent)
            set(FETCHCONTENT_QUIET OFF)
            if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/${VENDOR_DIR}/CMakeLists.txt")
                FetchContent_Declare(
                    ${PACKAGE_NAME}
                    SOURCE_DIR ${CMAKE_CURRENT_SOURCE_DIR}/${VENDOR_DIR}
                )
            else()
                FetchContent_Declare(
                    ${PACKAGE_NAME}
                    GIT_REPOSITORY ${GIT_REPO}
                    GIT_TAG ${GIT_TAG}
                    GIT_SHALLOW TRUE
                    GIT_PROGRESS TRUE
                )
            endif()
            FetchContent_MakeAvailable(${PACKAGE_NAME})
        else()
            message(STATUS "Found ${PACKAGE_NAME}: ${${PACKAGE_NAME}_DIR}")
        endif()
    endif()
endfunction()
