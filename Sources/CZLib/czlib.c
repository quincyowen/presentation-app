#include "czlib.h"

#include <stdlib.h>
#include <string.h>
#include <zlib.h>

void czlib_free(uint8_t *data) {
    free(data);
}

CZLibBytes czlib_decompress(const uint8_t *src, size_t src_len) {
    CZLibBytes result;
    result.data = NULL;
    result.count = 0;
    result.status = 1;
    if (src == NULL || src_len == 0 || src_len > 8000000) {
        return result;
    }

    size_t cap = src_len * 6;
    if (cap < 65536) {
        cap = 65536;
    }
    uint8_t *out = (uint8_t *)malloc(cap);
    if (out == NULL) {
        result.status = 2;
        return result;
    }

    z_stream stream;
    memset(&stream, 0, sizeof(stream));
    stream.next_in = (Bytef *)src;
    stream.avail_in = (uInt)src_len;
    if (inflateInit(&stream) != Z_OK) {
        free(out);
        result.status = 3;
        return result;
    }

    while (1) {
        if ((size_t)stream.total_out >= cap) {
            if (cap >= 20000000) {
                inflateEnd(&stream);
                free(out);
                result.status = 4;
                return result;
            }
            size_t next = cap * 2;
            uint8_t *grown = (uint8_t *)realloc(out, next);
            if (grown == NULL) {
                inflateEnd(&stream);
                free(out);
                result.status = 2;
                return result;
            }
            out = grown;
            cap = next;
        }
        stream.next_out = out + stream.total_out;
        stream.avail_out = (uInt)(cap - (size_t)stream.total_out);
        int rc = inflate(&stream, Z_NO_FLUSH);
        if (rc == Z_STREAM_END) {
            break;
        }
        if (rc != Z_OK) {
            inflateEnd(&stream);
            free(out);
            result.status = 5;
            return result;
        }
    }

    inflateEnd(&stream);
    result.data = out;
    result.count = (size_t)stream.total_out;
    result.status = 0;
    return result;
}
