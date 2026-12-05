#ifndef CZLIB_H
#define CZLIB_H

#include <stddef.h>
#include <stdint.h>

typedef struct CZLibBytes {
    uint8_t *data;
    size_t count;
    int status;
} CZLibBytes;

CZLibBytes czlib_decompress(const uint8_t *src, size_t src_len);
void czlib_free(uint8_t *data);

#endif
