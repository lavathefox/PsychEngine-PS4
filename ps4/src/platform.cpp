#include <stdint.h>
#include <string.h>
#include <stdio.h>
#include <stdlib.h>
#include <orbis/libkernel.h>
#include <orbis/VideoOut.h>
#include <orbis/Pad.h>
#include <orbis/UserService.h>
#include <orbis/AudioOut.h>

namespace {
const int W = 1920;
const int H = 1080;
const int FB_COUNT = 2;
const size_t FB_SIZE = (size_t)W * H * 4;
const int AUDIO_GRAIN = 256;

int video = -1;
OrbisKernelEqueue flipQueue;
void *videoMem = nullptr;
char *fb[FB_COUNT];
int cur = 0;
int frameId = 0;
bool videoReady = false;

int pad = -1;
OrbisPadData padData;

int audioPort = -1;
OrbisPthreadMutex audioMutex;
OrbisPthread audioThreadHandle;
int16_t *audioData = nullptr;
size_t audioFrames = 0;
size_t audioPos = 0;
bool audioLoop = false;
bool audioPlaying = false;
bool audioThreadStarted = false;

inline uint32_t enc(uint32_t rgb) { return 0x80000000u | (rgb & 0xFFFFFFu); }

bool initVideo()
{
    video = sceVideoOutOpen(ORBIS_VIDEO_USER_MAIN, ORBIS_VIDEO_OUT_BUS_MAIN, 0, 0);
    if (video < 0) return false;
    if (sceKernelCreateEqueue(&flipQueue, "psych flip queue") < 0) return false;
    sceVideoOutAddFlipEvent(flipQueue, video, 0);
    const size_t align = 0x200000;
    size_t total = (FB_SIZE * FB_COUNT + align - 1) / align * align;
    off_t directOff = 0;
    if (sceKernelAllocateDirectMemory(0, sceKernelGetDirectMemorySize(), total, align, 3, &directOff) < 0) return false;
    if (sceKernelMapDirectMemory(&videoMem, total, 0x33, 0, directOff, align) < 0) return false;
    for (int i = 0; i < FB_COUNT; i++) fb[i] = (char *)videoMem + FB_SIZE * i;
    OrbisVideoOutBufferAttribute attr;
    sceVideoOutSetBufferAttribute(&attr, 0x80000000, 1, 0, W, H, W);
    if (sceVideoOutRegisterBuffers(video, 0, (void **)fb, FB_COUNT, &attr) != 0) return false;
    sceVideoOutSetFlipRate(video, 0);
    memset(videoMem, 0, total);
    videoReady = true;
    return true;
}

bool initPad()
{
    if (scePadInit() != 0) return false;
    int32_t user = 0;
    if (sceUserServiceGetInitialUser(&user) != 0) return false;
    pad = scePadOpen(user, 0, 0, nullptr);
    return pad >= 0;
}

void *audioThread(void *)
{
    int16_t silence[AUDIO_GRAIN * 2];
    int16_t out[AUDIO_GRAIN * 2];
    memset(silence, 0, sizeof(silence));
    for (;;)
    {
        bool playing = false;
        {
            scePthreadMutexLock(&audioMutex);
            if (audioPlaying && audioData && audioFrames > 0)
            {
                size_t pos = audioPos;
                for (int i = 0; i < AUDIO_GRAIN; i++)
                {
                    if (pos >= audioFrames)
                    {
                        if (audioLoop) pos = 0;
                        else { audioPlaying = false; out[i * 2] = 0; out[i * 2 + 1] = 0; continue; }
                    }
                    out[i * 2] = audioData[pos * 2];
                    out[i * 2 + 1] = audioData[pos * 2 + 1];
                    pos++;
                }
                audioPos = pos;
                playing = true;
            }
            scePthreadMutexUnlock(&audioMutex);
        }
        sceAudioOutOutput(audioPort, playing ? (const void *)out : (const void *)silence);
    }
    return nullptr;
}

bool initAudio()
{
    if (sceAudioOutInit() != 0) return false;
    audioPort = sceAudioOutOpen(ORBIS_USER_SERVICE_USER_ID_SYSTEM, ORBIS_AUDIO_OUT_PORT_TYPE_MAIN, 0, AUDIO_GRAIN, 48000, ORBIS_AUDIO_OUT_PARAM_FORMAT_S16_STEREO);
    if (audioPort <= 0) return false;
    if (!audioThreadStarted)
    {
        audioThreadStarted = true;
        scePthreadMutexInit(&audioMutex, nullptr, "psych audio mutex");
        if (scePthreadCreate(&audioThreadHandle, nullptr, audioThread, nullptr, "psych audio") != 0) return false;
    }
    return true;
}

uint32_t rd32(const uint8_t *p) { return p[0] | (p[1] << 8) | (p[2] << 16) | ((uint32_t)p[3] << 24); }
uint16_t rd16(const uint8_t *p) { return p[0] | (p[1] << 8); }
}

extern "C" {

int ps4_init()
{
    setvbuf(stdout, nullptr, _IONBF, 0);
    sceUserServiceInitialize(nullptr);
    int ok = 0;
    if (initVideo()) ok |= 1;
    if (initPad()) ok |= 2;
    if (initAudio()) ok |= 4;
    return ok;
}

int ps4_width() { return W; }
int ps4_height() { return H; }

void ps4_clear(uint32_t rgb)
{
    if (!videoReady) return;
    uint32_t *p = (uint32_t *)fb[cur];
    uint32_t c = enc(rgb);
    for (size_t i = 0; i < (size_t)W * H; i++) p[i] = c;
}

void ps4_rect(int x, int y, int w, int h, uint32_t rgb)
{
    if (!videoReady) return;
    int x0 = x < 0 ? 0 : x, y0 = y < 0 ? 0 : y;
    int x1 = x + w > W ? W : x + w, y1 = y + h > H ? H : y + h;
    uint32_t c = enc(rgb);
    uint32_t *p = (uint32_t *)fb[cur];
    for (int yy = y0; yy < y1; yy++)
        for (int xx = x0; xx < x1; xx++) p[yy * W + xx] = c;
}

void ps4_blit(const uint8_t *rgba, int w, int h, int dx, int dy)
{
    if (!videoReady || !rgba) return;
    uint32_t *p = (uint32_t *)fb[cur];
    for (int y = 0; y < h; y++)
    {
        int py = dy + y;
        if (py < 0 || py >= H) continue;
        for (int x = 0; x < w; x++)
        {
            int px = dx + x;
            if (px < 0 || px >= W) continue;
            const uint8_t *s = rgba + ((size_t)y * w + x) * 4;
            uint32_t a = s[3];
            if (a == 0) continue;
            uint32_t d = p[py * W + px];
            if (a == 255)
            {
                p[py * W + px] = enc((s[0] << 16) | (s[1] << 8) | s[2]);
                continue;
            }
            uint32_t dr = (d >> 16) & 255, dg = (d >> 8) & 255, db = d & 255;
            uint32_t r = (s[0] * a + dr * (255 - a)) / 255;
            uint32_t g = (s[1] * a + dg * (255 - a)) / 255;
            uint32_t b = (s[2] * a + db * (255 - a)) / 255;
            p[py * W + px] = enc((r << 16) | (g << 8) | b);
        }
    }
}

void ps4_present()
{
    if (!videoReady) return;
    sceVideoOutSubmitFlip(video, cur, ORBIS_VIDEO_OUT_FLIP_VSYNC, frameId);
    for (;;)
    {
        OrbisVideoOutFlipStatus st;
        sceVideoOutGetFlipStatus(video, &st);
        if (st.flipArg == frameId) break;
        OrbisKernelEvent evt;
        int count;
        if (sceKernelWaitEqueue(flipQueue, &evt, 1, &count, 0) != 0) break;
    }
    frameId++;
    cur = (cur + 1) % FB_COUNT;
}

void ps4_pad_poll()
{
    if (pad < 0) return;
    scePadReadState(pad, &padData);
}

uint32_t ps4_pad_buttons() { return pad < 0 ? 0 : padData.buttons; }

int ps4_pad_axis(int i)
{
    if (pad < 0) return 128;
    switch (i)
    {
        case 0: return padData.leftStick.x;
        case 1: return padData.leftStick.y;
        case 2: return padData.rightStick.x;
        case 3: return padData.rightStick.y;
        case 4: return padData.analogButtons.l2;
        case 5: return padData.analogButtons.r2;
    }
    return 128;
}

int ps4_audio_play(const char *path, int loop)
{
    FILE *f = fopen(path, "rb");
    if (!f) return -1;
    fseek(f, 0, SEEK_END);
    long size = ftell(f);
    fseek(f, 0, SEEK_SET);
    if (size < 44) { fclose(f); return -2; }
    uint8_t *buf = (uint8_t *)malloc(size);
    if (!buf || fread(buf, 1, size, f) != (size_t)size) { fclose(f); free(buf); return -3; }
    fclose(f);
    if (memcmp(buf, "RIFF", 4) != 0 || memcmp(buf + 8, "WAVE", 4) != 0) { free(buf); return -4; }
    uint16_t fmt = 0, ch = 0, bits = 0;
    uint32_t rate = 0;
    const uint8_t *data = nullptr;
    uint32_t dataSize = 0;
    long off = 12;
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
            if (off + 8 + (long)dataSize > size) dataSize = (uint32_t)(size - off - 8);
            break;
        }
        off += 8 + len + (len & 1);
    }
    if (!data || fmt != 1 || bits != 16 || rate != 48000 || (ch != 1 && ch != 2)) { free(buf); return -5; }
    size_t frames = dataSize / (2 * ch);
    int16_t *pcm = (int16_t *)malloc(frames * 4);
    if (!pcm) { free(buf); return -6; }
    const int16_t *src = (const int16_t *)data;
    for (size_t i = 0; i < frames; i++)
    {
        pcm[i * 2] = src[i * ch];
        pcm[i * 2 + 1] = src[i * ch + (ch - 1)];
    }
    free(buf);
    int16_t *old;
    scePthreadMutexLock(&audioMutex);
    old = audioData;
    audioData = pcm;
    audioFrames = frames;
    audioPos = 0;
    audioLoop = loop != 0;
    audioPlaying = true;
    scePthreadMutexUnlock(&audioMutex);
    free(old);
    return 0;
}

void ps4_audio_stop()
{
    scePthreadMutexLock(&audioMutex);
    audioPlaying = false;
    scePthreadMutexUnlock(&audioMutex);
}

int ps4_audio_position_ms()
{
    scePthreadMutexLock(&audioMutex);
    uint64_t pos = audioPos;
    scePthreadMutexUnlock(&audioMutex);
    return (int)(pos * 1000 / 48000);
}

}
