#ifndef PA_MIX_H
#define PA_MIX_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Fixed caps keep the render thread off the allocator. */
#define PA_MIX_TRACKS 32
#define PA_MIX_SECTIONS 64
#define PA_MIX_PAIRS 16

typedef struct PAMixTrack {
    const float *pcm;
    int32_t frameCount;
    int32_t channels;
    int32_t outputPair;
    float volume;
    int32_t audible;
} PAMixTrack;

typedef struct PAMixState {
    int64_t sample;
    int64_t length;
    int64_t landingSample;
    int32_t landingTarget;
    int64_t sectionStart[PA_MIX_SECTIONS];
    int32_t sectionCount;
    int32_t loopOrVamp;
    int64_t fadeRemaining;
    double fadeTotal;
    int32_t playing;
    int64_t jumpError;
    int32_t hitBoundary;
    int32_t currentSection;
} PAMixState;

void pa_mix_state_clear(PAMixState *state);
void pa_mix_state_set_section(PAMixState *state, int32_t index, int64_t start);

/* mono, left, and right may be NULL. left[pair] and right[pair] are non-interleaved. */
void pa_mix_render(PAMixState *state, const PAMixTrack *tracks, int32_t trackCount,
                   int32_t frames, float *mono, float **left, float **right, int32_t pairCount);

typedef struct PAMixGraph PAMixGraph;

PAMixGraph *pa_mix_create(void);
void pa_mix_destroy(PAMixGraph *graph);

/* Replace stored PCM only while the render callback is not running. */
void pa_mix_reset_storage(PAMixGraph *graph);
int pa_mix_add_pcm(PAMixGraph *graph, const float *pcm, int32_t sampleCount,
                   int32_t channels, int32_t pair, float volume, int32_t audible);

void pa_mix_begin(PAMixGraph *graph);
void pa_mix_end(PAMixGraph *graph);
PAMixState *pa_mix_published(PAMixGraph *graph);
void pa_mix_set_track(PAMixGraph *graph, int32_t index, float volume, int32_t audible, int32_t pair);
void pa_mix_set_command(PAMixGraph *graph, uint32_t landingToken, uint32_t jumpToken,
                        int64_t jumpSample, uint32_t fadeToken, int64_t fadeFrames,
                        uint32_t playToken, uint32_t epoch);

/* abl is an AudioBufferList*. The callback does not allocate, lock, or enter Objective-C. */
void pa_mix_pull(PAMixGraph *graph, void *audioBufferList, uint32_t frames);

int64_t pa_mix_sample(const PAMixGraph *graph);
int32_t pa_mix_section(const PAMixGraph *graph);
int32_t pa_mix_playing(const PAMixGraph *graph);
int64_t pa_mix_jump_error(const PAMixGraph *graph);
int32_t pa_mix_queued(const PAMixGraph *graph);
uint32_t pa_mix_landing_ack(const PAMixGraph *graph);

#ifdef __cplusplus
}
#endif

#endif
