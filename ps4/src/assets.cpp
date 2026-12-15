#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
#include <math.h>

#ifndef alloca
#define alloca __builtin_alloca
#endif
#define STB_VORBIS_NO_STDIO
#define STB_VORBIS_NO_PUSHDATA_API
#include "stb_vorbis.c"

#define STB_IMAGE_IMPLEMENTATION
#define STBI_ONLY_PNG
#define STBI_NO_STDIO
#define STBI_NO_HDR
#define STBI_NO_LINEAR
#define STBI_NO_SIMD
#include "stb_image.h"

namespace {
uint8_t *readAll(const char *path, size_t *size)
{
    FILE *f = fopen(path, "rb");
    if (!f) return nullptr;
    fseek(f, 0, SEEK_END);
    long len = ftell(f);
    fseek(f, 0, SEEK_SET);
    if (len <= 0) { fclose(f); return nullptr; }
    uint8_t *buf = (uint8_t *)malloc((size_t)len);
    if (!buf || fread(buf, 1, (size_t)len, f) != (size_t)len) { fclose(f); free(buf); return nullptr; }
    fclose(f);
    *size = (size_t)len;
    return buf;
}

int16_t *toStereo48k(const int16_t *src, size_t frames, int ch, int rate, size_t *outFrames)
{
    if (frames == 0 || rate <= 0 || ch <= 0) return nullptr;
    size_t n = rate == 48000 ? frames : (size_t)((uint64_t)frames * 48000 / rate);
    if (n == 0) return nullptr;
    int16_t *out = (int16_t *)malloc(n * 4);
    if (!out) return nullptr;
    int right = ch > 1 ? 1 : 0;
    for (size_t i = 0; i < n; i++)
    {
        uint64_t num = (uint64_t)i * (uint64_t)rate;
        size_t i0 = (size_t)(num / 48000);
        int32_t frac = (int32_t)((num % 48000) * 256 / 48000);
        if (i0 >= frames) i0 = frames - 1;
        size_t i1 = i0 + 1 < frames ? i0 + 1 : i0;
        int32_t l0 = src[i0 * ch], l1 = src[i1 * ch];
        int32_t r0 = src[i0 * ch + right], r1 = src[i1 * ch + right];
        out[i * 2] = (int16_t)(l0 + (((l1 - l0) * frac) >> 8));
        out[i * 2 + 1] = (int16_t)(r0 + (((r1 - r0) * frac) >> 8));
    }
    *outFrames = n;
    return out;
}

uint32_t rd32(const uint8_t *p) { return p[0] | (p[1] << 8) | (p[2] << 16) | ((uint32_t)p[3] << 24); }
uint16_t rd16(const uint8_t *p) { return p[0] | (p[1] << 8); }

int16_t *decodeWav(const uint8_t *buf, size_t size, size_t *outFrames)
{
    if (size < 44 || memcmp(buf, "RIFF", 4) != 0 || memcmp(buf + 8, "WAVE", 4) != 0) return nullptr;
    uint16_t fmt = 0, ch = 0, bits = 0;
    uint32_t rate = 0;
    const uint8_t *data = nullptr;
    uint32_t dataSize = 0;
    size_t off = 12;
    while (off + 8 <= size)
    {
        uint32_t len = rd32(buf + off + 4);
        if (memcmp(buf + off, "fmt ", 4) == 0 && off + 8 + 16 <= size)
        {
            fmt = rd16(buf + off + 8);
            ch = rd16(buf + off + 10);
            rate = rd32(buf + off + 12);
            bits = rd16(buf + off + 22);
        }
        else if (memcmp(buf + off, "data", 4) == 0)
        {
            data = buf + off + 8;
            dataSize = len;
            if (off + 8 + dataSize > size) dataSize = (uint32_t)(size - off - 8);
            break;
        }
        off += 8 + (size_t)len + (len & 1);
    }
    if (!data || fmt != 1 || bits != 16 || ch < 1) return nullptr;
    return toStereo48k((const int16_t *)data, dataSize / (2 * ch), ch, (int)rate, outFrames);
}

bool endsWith(const char *s, const char *suffix)
{
    size_t a = strlen(s), b = strlen(suffix);
    if (a < b) return false;
    for (size_t i = 0; i < b; i++)
    {
        char c = s[a - b + i];
        if (c >= 'A' && c <= 'Z') c += 32;
        if (c != suffix[i]) return false;
    }
    return true;
}
}

extern "C" {

int16_t *ps4_audio_decode(const char *path, size_t *outFrames)
{
    size_t size = 0;
    uint8_t *buf = readAll(path, &size);
    if (!buf) return nullptr;
    int16_t *result = nullptr;
    if (endsWith(path, ".ogg"))
    {
        int ch = 0, rate = 0;
        short *pcm = nullptr;
        int frames = stb_vorbis_decode_memory(buf, (int)size, &ch, &rate, &pcm);
        if (pcm)
        {
            if (frames > 0) result = toStereo48k(pcm, (size_t)frames, ch, rate, outFrames);
            free(pcm);
        }
    }
    else
    {
        result = decodeWav(buf, size, outFrames);
    }
    free(buf);
    return result;
}

uint8_t *ps4_png_decode(const char *path, int *w, int *h)
{
    size_t size = 0;
    uint8_t *buf = readAll(path, &size);
    if (!buf) return nullptr;
    int comp = 0;
    uint8_t *px = stbi_load_from_memory(buf, (int)size, w, h, &comp, 4);
    free(buf);
    return px;
}

void ps4_png_free(uint8_t *px)
{
    stbi_image_free(px);
}

}
