#include "pa_ndi.h"

#include <stdio.h>
#include <string.h>

/* Linux stand-in so the Foundation tests can link. The macOS build uses pa_ndi.c. */

static const char *unavailable = "NDI is not available on this build.";

int pa_ndi_load(const char *explicit_path) {
    (void)explicit_path;
    return 0;
}

const char *pa_ndi_last_error(void) { return unavailable; }
const char *pa_ndi_version(void) { return "ndi-stub"; }
int pa_ndi_hx3_encode_available(void) { return 0; }
const char *pa_ndi_hx3_status(void) { return "not available"; }

PAFinder *pa_ndi_finder_create(void) { return NULL; }
void pa_ndi_finder_destroy(PAFinder *finder) { (void)finder; }
int pa_ndi_finder_poll(PAFinder *finder, PASourceInfo *out, int capacity, uint32_t wait_ms) {
    (void)finder;
    (void)out;
    (void)capacity;
    (void)wait_ms;
    return 0;
}

PASenderBridge *pa_sender_bridge_open(const char *shm_name, uint32_t width, uint32_t height, uint32_t stride, uint32_t fourcc, uint32_t fps_n, uint32_t fps_d, uint32_t frame_bytes, const char *source_name, const char *groups) {
    (void)shm_name; (void)width; (void)height; (void)stride; (void)fourcc;
    (void)fps_n; (void)fps_d; (void)frame_bytes; (void)source_name; (void)groups;
    return NULL;
}
void pa_sender_bridge_close(PASenderBridge *bridge) { (void)bridge; }
const char *pa_sender_bridge_shm_name(const PASenderBridge *bridge) { (void)bridge; return ""; }
void *pa_sender_bridge_slot_ptr(PASenderBridge *bridge, int slot) { (void)bridge; (void)slot; return NULL; }
uint32_t pa_sender_bridge_slot_bytes(const PASenderBridge *bridge) { (void)bridge; return 0; }
int pa_sender_bridge_acquire(PASenderBridge *bridge) { (void)bridge; return -1; }
void pa_sender_bridge_cancel(PASenderBridge *bridge, int slot) { (void)bridge; (void)slot; }
void pa_sender_bridge_publish(PASenderBridge *bridge, int slot, uint64_t frame, int64_t send_ns, const char *metadata_xml) {
    (void)bridge; (void)slot; (void)frame; (void)send_ns; (void)metadata_xml;
}
void pa_sender_bridge_owner_pulse(PASenderBridge *bridge) { (void)bridge; }
uint64_t pa_sender_bridge_heartbeat_ns(const PASenderBridge *bridge) { (void)bridge; return 0; }
uint32_t pa_sender_bridge_inside_send(const PASenderBridge *bridge) { (void)bridge; return 0; }
uint64_t pa_sender_bridge_frames_sent(const PASenderBridge *bridge) { (void)bridge; return 0; }
uint64_t pa_sender_bridge_frames_dropped(const PASenderBridge *bridge) { (void)bridge; return 0; }
int32_t pa_sender_bridge_connections(const PASenderBridge *bridge) { (void)bridge; return 0; }
void pa_sender_bridge_request_shutdown(PASenderBridge *bridge) { (void)bridge; }
void pa_sender_bridge_reset_slots(PASenderBridge *bridge) { (void)bridge; }

PARecvBridge *pa_recv_bridge_open(const char *shm_name, uint32_t frame_capacity) {
    (void)shm_name; (void)frame_capacity;
    return NULL;
}
void pa_recv_bridge_close(PARecvBridge *bridge) { (void)bridge; }
const char *pa_recv_bridge_shm_name(const PARecvBridge *bridge) { (void)bridge; return ""; }
void pa_recv_bridge_set_source(PARecvBridge *bridge, const char *name, const char *url) {
    (void)bridge; (void)name; (void)url;
}
void pa_recv_bridge_set_bandwidth(PARecvBridge *bridge, int32_t bandwidth) { (void)bridge; (void)bandwidth; }
void pa_recv_bridge_format(const PARecvBridge *bridge, uint32_t *width, uint32_t *height, uint32_t *fourcc) {
    (void)bridge;
    if (width) *width = 0;
    if (height) *height = 0;
    if (fourcc) *fourcc = 0;
}
void pa_recv_bridge_owner_pulse(PARecvBridge *bridge) { (void)bridge; }
void pa_recv_bridge_request_shutdown(PARecvBridge *bridge) { (void)bridge; }
int pa_recv_bridge_acquire_latest(PARecvBridge *bridge, uint64_t *frame, int64_t *send_ns, int64_t *recv_ns, uint32_t *fourcc, uint32_t *width, uint32_t *height, uint32_t *stride) {
    (void)bridge; (void)frame; (void)send_ns; (void)recv_ns; (void)fourcc; (void)width; (void)height; (void)stride;
    return 0;
}
void *pa_recv_bridge_slot_ptr(PARecvBridge *bridge, int slot) { (void)bridge; (void)slot; return NULL; }
void pa_recv_bridge_release(PARecvBridge *bridge, int slot) { (void)bridge; (void)slot; }
uint64_t pa_recv_bridge_heartbeat_ns(const PARecvBridge *bridge) { (void)bridge; return 0; }
uint32_t pa_recv_bridge_inside_recv(const PARecvBridge *bridge) { (void)bridge; return 0; }
uint64_t pa_recv_bridge_frames_received(const PARecvBridge *bridge) { (void)bridge; return 0; }
uint64_t pa_recv_bridge_frames_dropped(const PARecvBridge *bridge) { (void)bridge; return 0; }
int32_t pa_recv_bridge_connected(const PARecvBridge *bridge) { (void)bridge; return 0; }
uint32_t pa_recv_bridge_frame_bytes(const PARecvBridge *bridge) { (void)bridge; return 0; }
void pa_recv_bridge_reset_slots(PARecvBridge *bridge) { (void)bridge; }

int pa_ndi_sender_run(const char *shm_name) { (void)shm_name; return 1; }
int pa_ndi_receiver_run(const char *shm_name) { (void)shm_name; return 1; }
int pa_ndi_receive_test(const PAReceiveTestRequest *request) { (void)request; return 1; }
int pa_ndi_latency_probe(const char *output_query, int seconds, const char *json_path) {
    (void)output_query; (void)seconds; (void)json_path;
    return 1;
}
