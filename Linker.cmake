#============================ Build configuration =============================#

# Configure core type
set(CMAKE_C_FLAGS      "${CMAKE_C_FLAGS} ${MCPU_CORTEX_M0PLUS}")
set(CMAKE_CXX_FLAGS    "${CMAKE_CXX_FLAGS} ${MCPU_CORTEX_M0PLUS}")

# Configure FPU - Cortex-M0+ has no floating-point unit, floating-point
# operations are done by the software library
set(CMAKE_C_FLAGS      "${CMAKE_C_FLAGS} ${MFLOAT_ABI_SOFTWARE}")
set(CMAKE_CXX_FLAGS    "${CMAKE_CXX_FLAGS} ${MFLOAT_ABI_SOFTWARE}")

#============================== Constant values ===============================#

# Include current directory for provide headers include
include_directories(${CMAKE_CURRENT_SOURCE_DIR})

# Path to the folder with linker files
set(LINKER_FILES_PATH "${CMAKE_CURRENT_LIST_DIR}")

#=========================== Linker file selection ===========================#

set(LINKER_FILE_NAME "Linker.ld")

message(STATUS "MCU target: ${TARGET_MCU_FULL_NAME}")

# Generic extraction of the subfamily identifier (three chars right after the
# one-letter STM32 family code) from the STM32 MCU name. Works unchanged for
# both the generic placeholder form (e.g. STM32C031x6) and a full order code
# (e.g. STM32C031C6T6) - the subfamily code always sits in that position for
# either form.
string(REGEX MATCH "STM32.([0-9A-Z][0-9A-Z][0-9A-Z])" _ ${TARGET_MCU_FULL_NAME})
set(MCU_ID "${CMAKE_MATCH_1}")
message(STATUS "MCU_ID: ${MCU_ID}")

# Extraction of FLASH identification.
#
# Generic placeholder form (STM32C031x6): the flash-size letter is the char
# right after the literal "x" placeholder.
# Full order code form (STM32C031C6T6): the flash-size letter is the char
# right after the real pin-count/package letter ("C" here).
#
# Both forms put the flash-size letter one character after the subfamily
# code, so a single regex that treats that in-between character as a
# wildcard (instead of requiring the literal "x") covers both.
string(REGEX MATCH "STM32.[0-9A-Z][0-9A-Z][0-9A-Z].([0-9A-K])" _ ${TARGET_MCU_FULL_NAME})
set(MCU_FLASH_CODE "${CMAKE_MATCH_1}")
message(STATUS "MCU FLASH code: ${MCU_FLASH_CODE}")

# Decode RAM from MCU ID
# This values has to be set according to the MCU family because ST cannot unify
# their MCU naming convention.
# Sizes follow the CMSIS device headers (SRAM_SIZE_MAX): RAM is the single SRAM
# at 0x20000000. The message RAM of FDCAN (STM32C092, SRAMCAN) is a peripheral
# memory on APB - it is not part of RAM.
if(MCU_ID STREQUAL "011")

    set(RAM_SIZE    "6K")

elseif((MCU_ID STREQUAL "031") OR
       (MCU_ID STREQUAL "051")    )

    set(RAM_SIZE    "12K")

elseif(MCU_ID STREQUAL "071")

    set(RAM_SIZE    "24K")

elseif(MCU_ID STREQUAL "091")

    set(RAM_SIZE    "36K")

elseif(MCU_ID STREQUAL "092")

    set(RAM_SIZE    "30K")

else()
    set(RAM_SIZE    "0")
    message(SEND_ERROR "Unknown MCU type: ${MCU_ID}")
endif()

# Decode FLASH from MCU ID (STM32C0 devices have 16K - 256K FLASH)
if(MCU_FLASH_CODE STREQUAL "4")
    set(FLASH_SIZE_KB 16)
elseif(MCU_FLASH_CODE STREQUAL "6")
    set(FLASH_SIZE_KB 32)
elseif(MCU_FLASH_CODE STREQUAL "8")
    set(FLASH_SIZE_KB 64)
elseif(MCU_FLASH_CODE STREQUAL "B")
    set(FLASH_SIZE_KB 128)
elseif(MCU_FLASH_CODE STREQUAL "C")
    set(FLASH_SIZE_KB 256)
else()
    set(FLASH_SIZE_KB 0)
    message(SEND_ERROR "Unknown FLASH code: ${MCU_FLASH_CODE}")
endif()

set(FLASH_SIZE "${FLASH_SIZE_KB}K")

message(STATUS "RAM: ${RAM_SIZE}, FLASH: ${FLASH_SIZE}")


if(NOT DEFINED USER_DATA_SIZE)
    # Default value for USER_DATA_SIZE
    set(USER_DATA_SIZE "0")
    message(STATUS "USER_DATA_SIZE is not defined. Using default value.")
else()
    # Check if USER_DATA_SIZE is a valid number
    if(NOT USER_DATA_SIZE MATCHES "^[0-9]+$")
        message(FATAL_ERROR "USER_DATA_SIZE must be a number.")
    endif()
endif()

# STM32C0 FLASH is erased by pages of 2K (one bank on all lines). The USER_DATA
# region is placed at the end of FLASH, so it has to consist of whole pages,
# otherwise erasing the user data would erase application code as well.
if(USER_DATA_SIZE GREATER 0)

    set(FLASH_PAGE_SIZE 2048)

    math(EXPR FLASH_SIZE_BYTES       "${FLASH_SIZE_KB} * 1024")
    math(EXPR USER_DATA_PAGE_REM     "${USER_DATA_SIZE} % ${FLASH_PAGE_SIZE}")

    if(NOT USER_DATA_PAGE_REM EQUAL 0)
        message(FATAL_ERROR "USER_DATA_SIZE (${USER_DATA_SIZE}) must be a multiple "
                            "of the FLASH page size (${FLASH_PAGE_SIZE}).")
    endif()

    if(NOT USER_DATA_SIZE LESS FLASH_SIZE_BYTES)
        message(FATAL_ERROR "USER_DATA_SIZE (${USER_DATA_SIZE}) must be smaller "
                            "than FLASH size (${FLASH_SIZE_BYTES}).")
    endif()

endif()


set(LINKER_TEMPLATE "${CMAKE_CURRENT_LIST_DIR}/${LINKER_FILE_NAME}.in")
set(LINKER_SCRIPT   "${CMAKE_CURRENT_BINARY_DIR}/${LINKER_FILE_NAME}")

configure_file(${LINKER_TEMPLATE} ${LINKER_SCRIPT} @ONLY)

set(LINKER_SCRIPT "${CMAKE_CURRENT_BINARY_DIR}/${LINKER_FILE_NAME}" CACHE STRING "Linker script")
