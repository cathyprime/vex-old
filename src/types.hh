#pragma once
#ifdef __cplusplus
#include <cstddef>
#include <cstdint>
#else
#include <stddef.h>
#include <stdint.h>
#include <uchar.h>
#endif

typedef uint8_t u8;
typedef uint16_t u16;
typedef uint32_t u32;
typedef uint64_t u64;

typedef int8_t s8;
typedef int16_t s16;
typedef int32_t s32;
typedef int64_t s64;

typedef size_t usize;
typedef ptrdiff_t ssize;

#ifdef __cplusplus
typedef char8_t  char8;
typedef char16_t char16;
typedef char32_t char32;
#else
typedef char16_t char16;
typedef char32_t char32;
#endif

typedef float f32;
typedef double f64;
