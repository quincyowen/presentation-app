#include "pa_mix.h"

#include <CoreAudio/CoreAudioTypes.h>
#include <limits.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>

struct PAMixGraph {
    _Atomic uint32_t seq;
    PAMixState published;
    PAMixTrack tracks[PA_MIX_TRACKS];
    int32_t trackCount;
    uint32_t landingToken;
    uint32_t jumpToken;
    int64_t jumpSample;
    uint32_t fadeToken;
    int64_t fadeFrames;
    uint32_t playToken;
    uint32_t epoch;

    PAMixState audio;
    uint32_t appliedLanding;
    uint32_t appliedJump;
    uint32_t appliedFade;
    uint32_t appliedPlay;
    uint32_t audioEpoch;
    float *owned[PA_MIX_TRACKS];
    int32_t ownedCount;

    _Atomic int64_t sampleOut;
    _Atomic int32_t sectionOut;
    _Atomic int32_t playingOut;
    _Atomic int64_t jumpErrorOut;
    _Atomic int32_t queuedOut;
    _Atomic uint32_t landingAck;
};

void pa_mix_state_clear(PAMixState *state) {
    if (!state) return;
    memset(state, 0, sizeof(*state));
    state->landingSample = INT64_MAX;
    state->landingTarget = -1;
    state->fadeRemaining = -1;
    state->currentSection = -1;
}

void pa_mix_state_set_section(PAMixState *state, int32_t index, int64_t start) {
    if (!state || index < 0 || index >= PA_MIX_SECTIONS) return;
    state->sectionStart[index] = start;
}

static int section_index_at(const PAMixState *state, int64_t sample) {
    int found = -1;
    int32_t count = state->sectionCount;
    if (count > PA_MIX_SECTIONS) count = PA_MIX_SECTIONS;
    if (count < 0) count = 0;
    for (int32_t index = 0; index < count; index++) {
        if (state->sectionStart[index] <= sample) found = (int)index;
    }
    return found;
}

static int64_t section_end(const PAMixState *state, int index) {
    if (index < 0 || index >= state->sectionCount) return state->length;
    int64_t start = state->sectionStart[index];
    int64_t end = state->length > start ? state->length : start;
    int32_t count = state->sectionCount;
    if (count > PA_MIX_SECTIONS) count = PA_MIX_SECTIONS;
    for (int32_t cursor = 0; cursor < count; cursor++) {
        int64_t candidate = state->sectionStart[cursor];
        if (candidate > start && candidate < end) end = candidate;
    }
    return end;
}

static void perform_jump(PAMixState *state) {
    int target = state->landingTarget;
    if (target < 0 || target >= state->sectionCount || target >= PA_MIX_SECTIONS) {
        state->landingSample = INT64_MAX;
        state->landingTarget = -1;
        return;
    }
    state->jumpError = 0;
    state->hitBoundary = 0;
    state->sample = state->sectionStart[target];
    state->landingSample = INT64_MAX;
    state->landingTarget = -1;
    state->currentSection = target;
}

static int wrap_if_needed(PAMixState *state) {
    if (!state->loopOrVamp || state->landingSample != INT64_MAX) {
        state->hitBoundary = 0;
        return 0;
    }
    state->hitBoundary = 0;
    int32_t count = state->sectionCount;
    if (count > PA_MIX_SECTIONS) count = PA_MIX_SECTIONS;
    if (count < 0) count = 0;
    for (int32_t index = 0; index < count; index++) {
        if (state->sectionStart[index] == state->sample && index > 0) {
            state->sample = state->sectionStart[index - 1];
            return 1;
        }
    }
    if (state->sample >= state->length && state->length > 0) {
        int current = section_index_at(state, state->length - 1);
        if (current >= 0) {
            state->sample = state->sectionStart[current];
            return 1;
        }
    }
    return 0;
}

static float fade_gain(const PAMixState *state) {
    if (state->fadeRemaining < 0) return 1.f;
    double total = state->fadeTotal < 1.0 ? 1.0 : state->fadeTotal;
    double gain = (double)state->fadeRemaining / total;
    if (gain < 0) gain = 0;
    if (gain > 1) gain = 1;
    return (float)gain;
}

static void mix_range(PAMixState *state, const PAMixTrack *tracks, int32_t trackCount,
                      int32_t offset, int32_t count, float *mono,
                      float **left, float **right, int32_t pairCount) {
    float gain = fade_gain(state);
    int32_t safeTracks = trackCount;
    if (safeTracks > PA_MIX_TRACKS) safeTracks = PA_MIX_TRACKS;
    if (safeTracks < 0) safeTracks = 0;
    for (int32_t trackIndex = 0; trackIndex < safeTracks; trackIndex++) {
        const PAMixTrack *track = &tracks[trackIndex];
        const float *pcm = track->pcm;
        int32_t channels = track->channels > 0 ? track->channels : 1;
        int32_t pair = track->outputPair;
        float volume = track->volume;
        int audible = track->audible && pcm != NULL;
        float *destinationLeft = (audible && left && pair >= 0 && pair < pairCount) ? left[pair] : NULL;
        float *destinationRight = (audible && right && pair >= 0 && pair < pairCount) ? right[pair] : NULL;
        for (int32_t frame = 0; frame < count; frame++) {
            int64_t index = state->sample + (int64_t)frame;
            float sampleLeft = 0;
            float sampleRight = 0;
            if (pcm && index >= 0 && index < (int64_t)track->frameCount) {
                int64_t base = index * (int64_t)channels;
                sampleLeft = pcm[base];
                sampleRight = channels > 1 ? pcm[base + 1] : sampleLeft;
            }
            if (!audible) continue;
            if (mono) mono[offset + frame] += (sampleLeft + sampleRight) * 0.5f * volume * gain;
            if (destinationLeft) destinationLeft[offset + frame] += sampleLeft * volume * gain;
            if (destinationRight) destinationRight[offset + frame] += sampleRight * volume * gain;
        }
    }
    state->sample += count;
    int hit = 0;
    int32_t sections = state->sectionCount;
    if (sections > PA_MIX_SECTIONS) sections = PA_MIX_SECTIONS;
    if (sections < 0) sections = 0;
    for (int32_t index = 0; index < sections; index++) {
        if (state->sectionStart[index] == state->sample) {
            hit = 1;
            break;
        }
    }
    if (state->length > 0 && state->sample >= state->length) hit = 1;
    state->hitBoundary = hit;
    if (state->fadeRemaining >= 0) {
        int64_t remaining = state->fadeRemaining - (int64_t)count;
        state->fadeRemaining = remaining > 0 ? remaining : 0;
    }
}

void pa_mix_render(PAMixState *state, const PAMixTrack *tracks, int32_t trackCount,
                   int32_t frames, float *mono, float **left, float **right, int32_t pairCount) {
    if (!state || frames <= 0) return;
    if (!tracks) trackCount = 0;
    int32_t cursor = 0;
    while (cursor < frames) {
        if (!state->playing) break;
        if (state->landingSample != INT64_MAX && state->landingSample <= state->sample) {
            perform_jump(state);
            continue;
        }
        if (state->hitBoundary && wrap_if_needed(state)) continue;
        if (state->fadeRemaining == 0) {
            state->playing = 0;
            state->fadeRemaining = -1;
            break;
        }
        int32_t room = frames - cursor;
        int64_t best = -1;
        if (state->landingSample != INT64_MAX) {
            int64_t distance = state->landingSample - state->sample;
            if (distance < 0) distance = 0;
            best = distance;
        }
        if (state->loopOrVamp && state->landingSample == INT64_MAX) {
            int index = section_index_at(state, state->sample);
            if (index >= 0) {
                int64_t distance = section_end(state, index) - state->sample;
                if (distance < 0) distance = 0;
                if (best < 0 || distance < best) best = distance;
            }
        }
        if (state->fadeRemaining >= 0 && (best < 0 || state->fadeRemaining < best)) {
            best = state->fadeRemaining;
        }
        int32_t step = room;
        if (best >= 0 && best < (int64_t)step) step = (int32_t)best;
        if (step <= 0) break;
        mix_range(state, tracks, trackCount, cursor, step, mono, left, right, pairCount);
        cursor += step;
    }
    state->currentSection = section_index_at(state, state->sample);
}

PAMixGraph *pa_mix_create(void) {
    PAMixGraph *graph = calloc(1, sizeof(*graph));
    if (!graph) return NULL;
    pa_mix_state_clear(&graph->published);
    pa_mix_state_clear(&graph->audio);
    graph->fadeFrames = -1;
    return graph;
}

void pa_mix_reset_storage(PAMixGraph *graph) {
    if (!graph) return;
    for (int32_t index = 0; index < graph->ownedCount; index++) free(graph->owned[index]);
    graph->ownedCount = 0;
    graph->trackCount = 0;
    memset(graph->tracks, 0, sizeof(graph->tracks));
}

void pa_mix_destroy(PAMixGraph *graph) {
    if (!graph) return;
    pa_mix_reset_storage(graph);
    free(graph);
}

int pa_mix_add_pcm(PAMixGraph *graph, const float *pcm, int32_t sampleCount,
                   int32_t channels, int32_t pair, float volume, int32_t audible) {
    if (!graph || graph->trackCount >= PA_MIX_TRACKS || graph->ownedCount >= PA_MIX_TRACKS) return -1;
    int32_t channelCount = channels > 0 ? channels : 1;
    int32_t frames = sampleCount > 0 ? sampleCount / channelCount : 0;
    float *copy = NULL;
    if (sampleCount > 0 && pcm) {
        copy = malloc(sizeof(float) * (size_t)sampleCount);
        if (!copy) return -1;
        memcpy(copy, pcm, sizeof(float) * (size_t)sampleCount);
    }
    graph->owned[graph->ownedCount++] = copy;
    PAMixTrack *track = &graph->tracks[graph->trackCount++];
    track->pcm = copy;
    track->frameCount = frames;
    track->channels = channelCount;
    track->outputPair = pair;
    track->volume = volume;
    track->audible = audible ? 1 : 0;
    return 0;
}

void pa_mix_begin(PAMixGraph *graph) {
    if (!graph) return;
    atomic_fetch_add_explicit(&graph->seq, 1, memory_order_relaxed);
    atomic_thread_fence(memory_order_release);
}

void pa_mix_end(PAMixGraph *graph) {
    if (!graph) return;
    atomic_thread_fence(memory_order_release);
    atomic_fetch_add_explicit(&graph->seq, 1, memory_order_release);
}

PAMixState *pa_mix_published(PAMixGraph *graph) {
    return graph ? &graph->published : NULL;
}

void pa_mix_set_track(PAMixGraph *graph, int32_t index, float volume, int32_t audible, int32_t pair) {
    if (!graph || index < 0 || index >= graph->trackCount) return;
    graph->tracks[index].volume = volume;
    graph->tracks[index].audible = audible ? 1 : 0;
    graph->tracks[index].outputPair = pair;
}

void pa_mix_set_command(PAMixGraph *graph, uint32_t landingToken, uint32_t jumpToken,
                        int64_t jumpSample, uint32_t fadeToken, int64_t fadeFrames,
                        uint32_t playToken, uint32_t epoch) {
    if (!graph) return;
    graph->landingToken = landingToken;
    graph->jumpToken = jumpToken;
    graph->jumpSample = jumpSample;
    graph->fadeToken = fadeToken;
    graph->fadeFrames = fadeFrames;
    graph->playToken = playToken;
    graph->epoch = epoch;
}

static int copy_snapshot(PAMixGraph *graph, PAMixState *state, PAMixTrack *tracks, int32_t *trackCount,
                         uint32_t *landingToken, uint32_t *jumpToken, int64_t *jumpSample,
                         uint32_t *fadeToken, int64_t *fadeFrames, uint32_t *playToken, uint32_t *epoch) {
    for (int attempt = 0; attempt < 64; attempt++) {
        uint32_t start = atomic_load_explicit(&graph->seq, memory_order_acquire);
        if (start & 1u) continue;
        *state = graph->published;
        int32_t count = graph->trackCount;
        if (count < 0) count = 0;
        if (count > PA_MIX_TRACKS) count = PA_MIX_TRACKS;
        *trackCount = count;
        if (count > 0) memcpy(tracks, graph->tracks, sizeof(PAMixTrack) * (size_t)count);
        *landingToken = graph->landingToken;
        *jumpToken = graph->jumpToken;
        *jumpSample = graph->jumpSample;
        *fadeToken = graph->fadeToken;
        *fadeFrames = graph->fadeFrames;
        *playToken = graph->playToken;
        *epoch = graph->epoch;
        atomic_thread_fence(memory_order_acquire);
        uint32_t end = atomic_load_explicit(&graph->seq, memory_order_acquire);
        if (start == end) return 1;
    }
    return 0;
}

void pa_mix_pull(PAMixGraph *graph, void *audioBufferList, uint32_t frames) {
    if (!graph || !audioBufferList || frames == 0) return;
    AudioBufferList *buffers = audioBufferList;
    float *channels[32];
    int32_t channelCount = (int32_t)buffers->mNumberBuffers;
    if (channelCount > 32) channelCount = 32;
    if (channelCount < 0) channelCount = 0;
    for (int32_t index = 0; index < channelCount; index++) {
        channels[index] = buffers->mBuffers[index].mData;
        if (channels[index]) memset(channels[index], 0, sizeof(float) * (size_t)frames);
    }
    float *left[PA_MIX_PAIRS];
    float *right[PA_MIX_PAIRS];
    int32_t pairs = channelCount / 2;
    if (pairs > PA_MIX_PAIRS) pairs = PA_MIX_PAIRS;
    for (int32_t pair = 0; pair < pairs; pair++) {
        left[pair] = channels[pair * 2];
        right[pair] = channels[pair * 2 + 1];
    }

    PAMixState snap;
    PAMixTrack tracks[PA_MIX_TRACKS];
    int32_t trackCount = 0;
    uint32_t landingToken = 0, jumpToken = 0, fadeToken = 0, playToken = 0, epoch = 0;
    int64_t jumpSample = 0, fadeFrames = -1;
    if (!copy_snapshot(graph, &snap, tracks, &trackCount, &landingToken, &jumpToken, &jumpSample,
                       &fadeToken, &fadeFrames, &playToken, &epoch)) {
        return;
    }

    PAMixState *audio = &graph->audio;
    if (epoch != graph->audioEpoch) {
        *audio = snap;
        graph->audioEpoch = epoch;
        graph->appliedLanding = landingToken;
        graph->appliedJump = jumpToken;
        graph->appliedFade = fadeToken;
        graph->appliedPlay = playToken;
    } else {
        int64_t sample = audio->sample;
        int64_t fadeRemaining = audio->fadeRemaining;
        int32_t hit = audio->hitBoundary;
        int64_t jumpError = audio->jumpError;
        int64_t landing = audio->landingSample;
        int32_t landingTarget = audio->landingTarget;
        int32_t playing = audio->playing;
        *audio = snap;
        audio->sample = sample;
        audio->fadeRemaining = fadeRemaining;
        audio->hitBoundary = hit;
        audio->jumpError = jumpError;
        audio->landingSample = landing;
        audio->landingTarget = landingTarget;
        audio->playing = playing;
        if (!snap.playing) audio->playing = 0;
        else if (playToken != graph->appliedPlay) {
            audio->playing = 1;
            graph->appliedPlay = playToken;
        }
        if (landingToken != graph->appliedLanding) {
            audio->landingSample = snap.landingSample;
            audio->landingTarget = snap.landingTarget;
            graph->appliedLanding = landingToken;
        }
        if (jumpToken != graph->appliedJump) {
            audio->sample = jumpSample;
            audio->hitBoundary = 0;
            audio->landingSample = INT64_MAX;
            audio->landingTarget = -1;
            audio->jumpError = 0;
            graph->appliedJump = jumpToken;
        }
        if (fadeToken != graph->appliedFade) {
            audio->fadeRemaining = fadeFrames;
            graph->appliedFade = fadeToken;
        }
    }

    pa_mix_render(audio, tracks, trackCount, (int32_t)frames, NULL,
                  pairs > 0 ? left : NULL, pairs > 0 ? right : NULL, pairs);
    atomic_store_explicit(&graph->sampleOut, audio->sample, memory_order_release);
    atomic_store_explicit(&graph->sectionOut, audio->currentSection, memory_order_release);
    atomic_store_explicit(&graph->playingOut, audio->playing, memory_order_release);
    atomic_store_explicit(&graph->jumpErrorOut, audio->jumpError, memory_order_release);
    atomic_store_explicit(&graph->queuedOut, audio->landingSample != INT64_MAX, memory_order_release);
    atomic_store_explicit(&graph->landingAck, graph->appliedLanding, memory_order_release);
}

int64_t pa_mix_sample(const PAMixGraph *graph) {
    return graph ? atomic_load_explicit(&graph->sampleOut, memory_order_acquire) : 0;
}

int32_t pa_mix_section(const PAMixGraph *graph) {
    return graph ? atomic_load_explicit(&graph->sectionOut, memory_order_acquire) : -1;
}

int32_t pa_mix_playing(const PAMixGraph *graph) {
    return graph ? atomic_load_explicit(&graph->playingOut, memory_order_acquire) : 0;
}

int64_t pa_mix_jump_error(const PAMixGraph *graph) {
    return graph ? atomic_load_explicit(&graph->jumpErrorOut, memory_order_acquire) : 0;
}

int32_t pa_mix_queued(const PAMixGraph *graph) {
    return graph ? atomic_load_explicit(&graph->queuedOut, memory_order_acquire) : 0;
}

uint32_t pa_mix_landing_ack(const PAMixGraph *graph) {
    return graph ? atomic_load_explicit(&graph->landingAck, memory_order_acquire) : 0;
}
