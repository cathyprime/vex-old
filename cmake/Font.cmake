set(FONT_DIR "${CMAKE_SOURCE_DIR}/resources/fonts")
set(FONT_ZIP_FILE "${FONT_DIR}/Iosevka.zip")
set(FONT_EXTRACT_DIR "${FONT_DIR}/iosevka")
set(FONT_TTC_FILE "${FONT_EXTRACT_DIR}/Iosevka-Regular.ttc")
set(FONT_C_FILE "${CMAKE_BINARY_DIR}/src/iosevka.c")
set(FONT_VAR_NAME "Iosevka_Regular_ttc")

file(MAKE_DIRECTORY "${FONT_DIR}")

if(NOT EXISTS "${FONT_TTC_FILE}")
    if(NOT EXISTS "${FONT_ZIP_FILE}")
        message(STATUS "Downloading font: ${FONT_ZIP_FILE} ...")
        file(DOWNLOAD
            "https://github.com/be5invis/Iosevka/releases/download/v34.0.0/PkgTTC-Iosevka-34.0.0.zip"
            "${FONT_ZIP_FILE}"
            STATUS DOWNLOAD_STATUS
            SHOW_PROGRESS
        )
        list(GET DOWNLOAD_STATUS 0 DOWNLOAD_CODE)
        if(NOT DOWNLOAD_CODE EQUAL 0)
            message(FATAL_ERROR "Failed to download font")
        endif()
    endif()

    find_program(UNZIP_EXECUTABLE unzip REQUIRED)
    add_custom_command(
        OUTPUT "${FONT_TTC_FILE}"
        COMMAND ${CMAKE_COMMAND} -E make_directory "${FONT_EXTRACT_DIR}"
        COMMAND ${UNZIP_EXECUTABLE} -o "${FONT_ZIP_FILE}" -d "${FONT_EXTRACT_DIR}"
        VERBATIM
    )
endif()

if(NOT EXISTS "${FONT_C_FILE}")
    find_program(XXD_EXECUTABLE xxd REQUIRED)
    get_filename_component(FONT_C_DIR "${FONT_C_FILE}" DIRECTORY)
    add_custom_command(
        OUTPUT "${FONT_C_FILE}"
        DEPENDS "${FONT_TTC_FILE}"
        COMMAND ${CMAKE_COMMAND} -E make_directory "${FONT_C_DIR}"
        COMMAND ${XXD_EXECUTABLE} -i -n ${FONT_VAR_NAME} "${FONT_TTC_FILE}" > "${FONT_C_FILE}"
        VERBATIM
    )
endif()

add_custom_target(font ALL DEPENDS "${FONT_C_FILE}")
set(GENERATED_FONT_C "${FONT_C_FILE}")
