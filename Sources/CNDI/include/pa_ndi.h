#ifndef PA_NDI_H
#define PA_NDI_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    PA_SLOT_FREE = 0,
    PA_SLOT_READY = 1,
    PA_SLOT_BUSY = 2,
    PA_SLOT_WRITING = 4,
    PA_SLOT_COUNT = 3
};

int pa_ndi_load(const char *explicit_path);
const char *pa_ndi_last_error(void);
const char *pa_ndi_version(void);
int pa_ndi_hx3_encode_available(void);
const char *pa_ndi_hx3_status(void);

typedef struct PASourceInfo {
    char name[512];
    char url[512];
} PASourceInfo;

typedef struct PAFinder PAFinder;
PAFinder *pa_ndi_finder_create(void);
void pa_ndi_finder_destroy(PAFinder *finder);
int pa_ndi_finder_poll(PAFinder *finder, PASourceInfo *out, int capacity, uint32_t wait_ms);

typedef struct PASenderBridge PASenderBridge;
PASenderBridge *pa_sender_bridge_open(
    const char *shm_name,
    uint32_t width,
    uint32_t height,
    uint32_t stride,
    uint32_t fourcc,
    uint32_t fps_n,
    uint32_t fps_d,
    uint32_t frame_bytes,
    const char *source_name,
    const char *groups
);
void pa_sender_bridge_close(PASenderBridge *bridge);
const char *pa_sender_bridge_shm_name(const PASenderBridge *bridge);
void *pa_sender_bridge_slot_ptr(PASenderBridge *bridge, int slot);
uint32_t pa_sender_bridge_slot_bytes(const PASenderBridge *bridge);
int pa_sender_bridge_acquire(PASenderBridge *bridge);
void pa_sender_bridge_cancel(PASenderBridge *bridge, int slot);
void pa_sender_bridge_publish(PASenderBridge *bridge, int slot, uint64_t frame, int64_t send_ns, const char *metadata_xml);
void pa_sender_bridge_owner_pulse(PASenderBridge *bridge);
uint64_t pa_sender_bridge_heartbeat_ns(const PASenderBridge *bridge);
uint32_t pa_sender_bridge_inside_send(const PASenderBridge *bridge);
uint64_t pa_sender_bridge_frames_sent(const PASenderBridge *bridge);
uint64_t pa_sender_bridge_frames_dropped(const PASenderBridge *bridge);
int32_t pa_sender_bridge_connections(const PASenderBridge *bridge);
void pa_sender_bridge_request_shutdown(PASenderBridge *bridge);
void pa_sender_bridge_reset_slots(PASenderBridge *bridge);

typedef struct PARecvBridge PARecvBridge;
PARecvBridge *pa_recv_bridge_open(const char *shm_name, uint32_t frame_capacity);
void pa_recv_bridge_close(PARecvBridge *bridge);
const char *pa_recv_bridge_shm_name(const PARecvBridge *bridge);
void pa_recv_bridge_set_source(PARecvBridge *bridge, const char *name, const char *url);
/* 100 is the full stream. 0 is the low-bandwidth proxy. */
void pa_recv_bridge_set_bandwidth(PARecvBridge *bridge, int32_t bandwidth);
void pa_recv_bridge_format(const PARecvBridge *bridge, uint32_t *width, uint32_t *height, uint32_t *fourcc);
void pa_recv_bridge_owner_pulse(PARecvBridge *bridge);
void pa_recv_bridge_request_shutdown(PARecvBridge *bridge);
int pa_recv_bridge_acquire_latest(PARecvBridge *bridge, uint64_t *frame, int64_t *send_ns, int64_t *recv_ns, uint32_t *fourcc, uint32_t *width, uint32_t *height, uint32_t *stride);
void *pa_recv_bridge_slot_ptr(PARecvBridge *bridge, int slot);
void pa_recv_bridge_release(PARecvBridge *bridge, int slot);
uint64_t pa_recv_bridge_heartbeat_ns(const PARecvBridge *bridge);
uint32_t pa_recv_bridge_inside_recv(const PARecvBridge *bridge);
uint64_t pa_recv_bridge_frames_received(const PARecvBridge *bridge);
uint64_t pa_recv_bridge_frames_dropped(const PARecvBridge *bridge);
int32_t pa_recv_bridge_connected(const PARecvBridge *bridge);
uint32_t pa_recv_bridge_frame_bytes(const PARecvBridge *bridge);
void pa_recv_bridge_reset_slots(PARecvBridge *bridge);

int pa_ndi_sender_run(const char *shm_name);
int pa_ndi_receiver_run(const char *shm_name);

typedef struct PAReceiveTestRequest {
    const char *source_a;
    const char *source_b;
    int seconds;
    const char *json_path;
} PAReceiveTestRequest;

int pa_ndi_receive_test(const PAReceiveTestRequest *request);

/* Sends a frame-numbered pattern and measures how many frames behind `output_query` is. */
int pa_ndi_latency_probe(const char *output_query, int seconds, const char *json_path);

#ifdef __cplusplus
}
#endif

#endif
