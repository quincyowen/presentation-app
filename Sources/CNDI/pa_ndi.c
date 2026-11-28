#include "pa_ndi.h"

#include <Processing.NDI.Lib.h>

#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <mach/mach_time.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

static char g_error[512];
static pthread_mutex_t g_error_lock = PTHREAD_MUTEX_INITIALIZER;

static void set_error(const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    pthread_mutex_lock(&g_error_lock);
    vsnprintf(g_error, sizeof(g_error), fmt, ap);
    pthread_mutex_unlock(&g_error_lock);
    va_end(ap);
}

const char *pa_ndi_last_error(void) {
    return g_error;
}

static int64_t now_ns(void) {
    static mach_timebase_info_data_t info;
    static int ready = 0;
    if (!ready) {
        mach_timebase_info(&info);
        ready = 1;
    }
    return (int64_t)((mach_absolute_time() * info.numer) / info.denom);
}

static size_t page_size(void) {
    long p = sysconf(_SC_PAGESIZE);
    if (p < 4096) {
        return 16384;
    }
    return (size_t)p;
}

static size_t align_up(size_t value, size_t page) {
    return (value + page - 1) & ~(page - 1);
}

typedef bool (*pfn_initialize)(void);
typedef void (*pfn_destroy)(void);
typedef const char *(*pfn_version)(void);
typedef NDIlib_send_instance_t (*pfn_send_create)(const NDIlib_send_create_t *);
typedef void (*pfn_send_destroy)(NDIlib_send_instance_t);
typedef void (*pfn_send_video_async)(NDIlib_send_instance_t, const NDIlib_video_frame_v2_t *);
typedef int (*pfn_send_connections)(NDIlib_send_instance_t, uint32_t);
typedef NDIlib_find_instance_t (*pfn_find_create)(const NDIlib_find_create_t *);
typedef void (*pfn_find_destroy)(NDIlib_find_instance_t);
typedef const NDIlib_source_t *(*pfn_find_sources)(NDIlib_find_instance_t, uint32_t *);
typedef bool (*pfn_find_wait)(NDIlib_find_instance_t, uint32_t);
typedef NDIlib_recv_instance_t (*pfn_recv_create)(const NDIlib_recv_create_v3_t *);
typedef void (*pfn_recv_destroy)(NDIlib_recv_instance_t);
typedef NDIlib_frame_type_e (*pfn_recv_capture)(
    NDIlib_recv_instance_t,
    NDIlib_video_frame_v2_t *,
    NDIlib_audio_frame_v2_t *,
    NDIlib_metadata_frame_t *,
    uint32_t
);
typedef void (*pfn_recv_free_video)(NDIlib_recv_instance_t, const NDIlib_video_frame_v2_t *);
typedef void (*pfn_recv_perf)(NDIlib_recv_instance_t, NDIlib_recv_performance_t *, NDIlib_recv_performance_t *);
typedef void (*pfn_recv_queue)(NDIlib_recv_instance_t, NDIlib_recv_queue_t *);
typedef bool (*pfn_recv_set_delay)(NDIlib_recv_instance_t, int);

static struct {
    void *handle;
    pfn_initialize initialize;
    pfn_destroy destroy;
    pfn_version version;
    pfn_send_create send_create;
    pfn_send_destroy send_destroy;
    pfn_send_video_async send_video_async;
    pfn_send_connections send_connections;
    pfn_find_create find_create;
    pfn_find_destroy find_destroy;
    pfn_find_sources find_sources;
    pfn_find_wait find_wait;
    pfn_recv_create recv_create;
    pfn_recv_destroy recv_destroy;
    pfn_recv_capture recv_capture;
    pfn_recv_free_video recv_free_video;
    pfn_recv_perf recv_perf;
    pfn_recv_queue recv_queue;
    pfn_recv_set_delay recv_set_delay;
    int initialized;
    int hx3;
    char hx3_status[160];
    char version_text[64];
} g_ndi;

static void *must_sym(void *handle, const char *name) {
    void *sym = dlsym(handle, name);
    if (!sym) {
        set_error("NDI is missing %s (%s)", name, dlerror());
    }
    return sym;
}

int pa_ndi_load(const char *explicit_path) {
    if (g_ndi.initialized) {
        return 1;
    }
    const char *candidates[6];
    int count = 0;
    if (explicit_path && explicit_path[0]) {
        candidates[count++] = explicit_path;
    }
    const char *env = getenv("PRESENTATION_NDI_LIBRARY");
    if (env && env[0]) {
        candidates[count++] = env;
    }
    candidates[count++] = "/Library/NDI SDK for Apple/lib/macOS/libndi.dylib";
    candidates[count++] = "/usr/local/lib/libndi.dylib";
    candidates[count] = NULL;

    for (int i = 0; candidates[i] != NULL; i++) {
        g_ndi.handle = dlopen(candidates[i], RTLD_LOCAL | RTLD_NOW);
        if (g_ndi.handle) {
            break;
        }
    }
    if (!g_ndi.handle) {
        set_error("Could not load libndi.dylib (%s)", dlerror());
        return 0;
    }

#define LOAD(field, name)                                      \
    do {                                                       \
        g_ndi.field = (typeof(g_ndi.field))must_sym(g_ndi.handle, name); \
        if (!g_ndi.field) {                                    \
            return 0;                                          \
        }                                                      \
    } while (0)

    LOAD(initialize, "NDIlib_initialize");
    LOAD(destroy, "NDIlib_destroy");
    LOAD(version, "NDIlib_version");
    LOAD(send_create, "NDIlib_send_create");
    LOAD(send_destroy, "NDIlib_send_destroy");
    LOAD(send_video_async, "NDIlib_send_send_video_async_v2");
    LOAD(send_connections, "NDIlib_send_get_no_connections");
    LOAD(find_create, "NDIlib_find_create_v2");
    LOAD(find_destroy, "NDIlib_find_destroy");
    LOAD(find_sources, "NDIlib_find_get_current_sources");
    LOAD(find_wait, "NDIlib_find_wait_for_sources");
    LOAD(recv_create, "NDIlib_recv_create_v3");
    LOAD(recv_destroy, "NDIlib_recv_destroy");
    LOAD(recv_capture, "NDIlib_recv_capture_v2");
    LOAD(recv_free_video, "NDIlib_recv_free_video_v2");
    LOAD(recv_perf, "NDIlib_recv_get_performance");
#undef LOAD
    g_ndi.recv_queue = (pfn_recv_queue)dlsym(g_ndi.handle, "NDIlib_recv_get_queue");
    g_ndi.recv_set_delay = (pfn_recv_set_delay)dlsym(g_ndi.handle, "NDIlib_recv_set_video_delay");

    if (!g_ndi.initialize()) {
        set_error("NDIlib_initialize returned false");
        return 0;
    }
    const char *ver = g_ndi.version();
    snprintf(g_ndi.version_text, sizeof(g_ndi.version_text), "%s", ver ? ver : "unknown");

    /* The public SDK send path has no HX encoder entry point. A future Advanced
       SDK would export one of these. Until then, HX3 stays unavailable. */
    void *encoder = dlsym(g_ndi.handle, "NDIlib_encoder_create");
    void *scatter = dlsym(g_ndi.handle, "NDIlib_send_send_video_scatter");
    if (encoder || scatter) {
        g_ndi.hx3 = 1;
        snprintf(g_ndi.hx3_status, sizeof(g_ndi.hx3_status), "NDI HX encode symbols are present");
    } else {
        g_ndi.hx3 = 0;
        snprintf(g_ndi.hx3_status, sizeof(g_ndi.hx3_status), "requires NDI Advanced licence");
    }
    g_ndi.initialized = 1;
    return 1;
}

const char *pa_ndi_version(void) {
    if (!pa_ndi_load(NULL)) {
        return "";
    }
    return g_ndi.version_text;
}

int pa_ndi_hx3_encode_available(void) {
    if (!pa_ndi_load(NULL)) {
        return 0;
    }
    return g_ndi.hx3;
}

const char *pa_ndi_hx3_status(void) {
    if (!pa_ndi_load(NULL)) {
        return "requires NDI Advanced licence";
    }
    return g_ndi.hx3_status;
}

struct PAFinder {
    NDIlib_find_instance_t finder;
};

PAFinder *pa_ndi_finder_create(void) {
    if (!pa_ndi_load(NULL)) {
        return NULL;
    }
    PAFinder *finder = calloc(1, sizeof(PAFinder));
    if (!finder) {
        return NULL;
    }
    NDIlib_find_create_t create;
    memset(&create, 0, sizeof(create));
    create.show_local_sources = true;
    create.p_groups = NULL;
    create.p_extra_ips = NULL;
    finder->finder = g_ndi.find_create(&create);
    if (!finder->finder) {
        set_error("NDIlib_find_create_v2 failed");
        free(finder);
        return NULL;
    }
    return finder;
}

void pa_ndi_finder_destroy(PAFinder *finder) {
    if (!finder) {
        return;
    }
    if (finder->finder) {
        g_ndi.find_destroy(finder->finder);
    }
    free(finder);
}

int pa_ndi_finder_poll(PAFinder *finder, PASourceInfo *out, int capacity, uint32_t wait_ms) {
    if (!finder || !finder->finder || !out || capacity <= 0) {
        return 0;
    }
    g_ndi.find_wait(finder->finder, wait_ms);
    uint32_t count = 0;
    const NDIlib_source_t *sources = g_ndi.find_sources(finder->finder, &count);
    int written = 0;
    for (uint32_t i = 0; i < count && written < capacity; i++) {
        memset(&out[written], 0, sizeof(out[written]));
        if (sources[i].p_ndi_name) {
            snprintf(out[written].name, sizeof(out[written].name), "%s", sources[i].p_ndi_name);
        }
        if (sources[i].p_url_address) {
            snprintf(out[written].url, sizeof(out[written].url), "%s", sources[i].p_url_address);
        }
        written++;
    }
    return written;
}

#define PA_MAGIC_SEND 0x5041534eu
#define PA_MAGIC_RECV 0x50415243u

typedef struct SenderHeader {
    uint32_t magic;
    uint32_t version;
    uint32_t width;
    uint32_t height;
    uint32_t stride;
    uint32_t fourcc;
    uint32_t fps_n;
    uint32_t fps_d;
    uint32_t frame_bytes;
    uint32_t slot_capacity;
    _Atomic uint32_t shutdown;
    _Atomic uint64_t owner_heartbeat_ns;
    _Atomic uint64_t heartbeat_ns;
    _Atomic uint32_t inside_send;
    _Atomic uint64_t frames_sent;
    _Atomic uint64_t frames_dropped;
    _Atomic int32_t connections;
    _Atomic uint32_t slot_state[PA_SLOT_COUNT];
    _Atomic uint64_t slot_frame[PA_SLOT_COUNT];
    _Atomic int64_t slot_send_ns[PA_SLOT_COUNT];
    char source_name[128];
    char groups[128];
    char slot_meta[PA_SLOT_COUNT][320];
} SenderHeader;

typedef struct RecvHeader {
    uint32_t magic;
    uint32_t version;
    uint32_t width;
    uint32_t height;
    uint32_t stride;
    uint32_t fourcc;
    uint32_t frame_bytes;
    uint32_t slot_capacity;
    _Atomic uint32_t shutdown;
    _Atomic uint32_t source_generation;
    _Atomic uint64_t owner_heartbeat_ns;
    _Atomic uint64_t heartbeat_ns;
    _Atomic uint32_t inside_recv;
    _Atomic uint64_t frames_received;
    _Atomic uint64_t frames_dropped;
    _Atomic int32_t connected;
    _Atomic uint32_t latest_slot;
    _Atomic uint32_t slot_state[PA_SLOT_COUNT];
    _Atomic uint64_t slot_frame[PA_SLOT_COUNT];
    _Atomic int64_t slot_send_ns[PA_SLOT_COUNT];
    _Atomic int64_t slot_recv_ns[PA_SLOT_COUNT];
    char source_name[256];
    char source_url[512];
    char last_error[256];
    /* 100 = full bandwidth, 0 = lowest. Set before the receiver is created. */
    _Atomic int32_t bandwidth;
} RecvHeader;

struct PASenderBridge {
    char shm_name[64];
    int fd;
    size_t map_bytes;
    SenderHeader *header;
};

struct PARecvBridge {
    char shm_name[64];
    int fd;
    size_t map_bytes;
    RecvHeader *header;
};

static void *slot_base(void *header, uint32_t capacity, int slot) {
    uint8_t *bytes = (uint8_t *)header;
    size_t header_bytes = page_size();
    return bytes + header_bytes + (size_t)slot * (size_t)capacity;
}

static int map_shm(const char *name, size_t bytes, int create, int *fd, void **mapped) {
    if (create) {
        shm_unlink(name);
    }
    int flags = create ? (O_CREAT | O_RDWR) : O_RDWR;
    int handle = shm_open(name, flags, 0600);
    if (handle < 0) {
        set_error("shm_open %s failed: %s", name, strerror(errno));
        return 0;
    }
    if (create) {
        if (ftruncate(handle, (off_t)bytes) != 0) {
            set_error("ftruncate %s failed: %s", name, strerror(errno));
            close(handle);
            shm_unlink(name);
            return 0;
        }
    }
    void *mem = mmap(NULL, bytes, PROT_READ | PROT_WRITE, MAP_SHARED, handle, 0);
    if (mem == MAP_FAILED) {
        set_error("mmap %s failed: %s", name, strerror(errno));
        close(handle);
        if (create) {
            shm_unlink(name);
        }
        return 0;
    }
    *fd = handle;
    *mapped = mem;
    return 1;
}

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
) {
    if (!shm_name || !shm_name[0] || frame_bytes == 0) {
        set_error("sender bridge missing name or frame size");
        return NULL;
    }
    size_t page = page_size();
    uint32_t capacity = (uint32_t)align_up(frame_bytes, page);
    size_t map_bytes = page + (size_t)PA_SLOT_COUNT * (size_t)capacity;
    PASenderBridge *bridge = calloc(1, sizeof(PASenderBridge));
    if (!bridge) {
        return NULL;
    }
    snprintf(bridge->shm_name, sizeof(bridge->shm_name), "%s", shm_name);
    void *mapped = NULL;
    if (!map_shm(shm_name, map_bytes, 1, &bridge->fd, &mapped)) {
        free(bridge);
        return NULL;
    }
    memset(mapped, 0, map_bytes);
    SenderHeader *header = mapped;
    header->magic = PA_MAGIC_SEND;
    header->version = 1;
    header->width = width;
    header->height = height;
    header->stride = stride;
    header->fourcc = fourcc;
    header->fps_n = fps_n;
    header->fps_d = fps_d == 0 ? 1 : fps_d;
    header->frame_bytes = frame_bytes;
    header->slot_capacity = capacity;
    atomic_store(&header->owner_heartbeat_ns, (uint64_t)now_ns());
    if (source_name) {
        snprintf(header->source_name, sizeof(header->source_name), "%s", source_name);
    }
    if (groups) {
        snprintf(header->groups, sizeof(header->groups), "%s", groups);
    }
    bridge->map_bytes = map_bytes;
    bridge->header = header;
    return bridge;
}

void pa_sender_bridge_close(PASenderBridge *bridge) {
    if (!bridge) {
        return;
    }
    if (bridge->header) {
        atomic_store(&bridge->header->shutdown, 1);
        munmap(bridge->header, bridge->map_bytes);
    }
    if (bridge->fd >= 0) {
        close(bridge->fd);
    }
    if (bridge->shm_name[0]) {
        shm_unlink(bridge->shm_name);
    }
    free(bridge);
}

const char *pa_sender_bridge_shm_name(const PASenderBridge *bridge) {
    return bridge ? bridge->shm_name : "";
}

void *pa_sender_bridge_slot_ptr(PASenderBridge *bridge, int slot) {
    if (!bridge || slot < 0 || slot >= PA_SLOT_COUNT) {
        return NULL;
    }
    return slot_base(bridge->header, bridge->header->slot_capacity, slot);
}

uint32_t pa_sender_bridge_slot_bytes(const PASenderBridge *bridge) {
    return bridge ? bridge->header->slot_capacity : 0;
}

int pa_sender_bridge_acquire(PASenderBridge *bridge) {
    if (!bridge) {
        return -1;
    }
    for (int i = 0; i < PA_SLOT_COUNT; i++) {
        uint32_t expected = PA_SLOT_FREE;
        if (atomic_compare_exchange_strong(&bridge->header->slot_state[i], &expected, PA_SLOT_WRITING)) {
            return i;
        }
    }
    return -1;
}

void pa_sender_bridge_cancel(PASenderBridge *bridge, int slot) {
    if (!bridge || slot < 0 || slot >= PA_SLOT_COUNT) {
        return;
    }
    atomic_store(&bridge->header->slot_state[slot], PA_SLOT_FREE);
}

void pa_sender_bridge_publish(PASenderBridge *bridge, int slot, uint64_t frame, int64_t send_ns, const char *metadata_xml) {
    if (!bridge || slot < 0 || slot >= PA_SLOT_COUNT) {
        return;
    }
    atomic_store(&bridge->header->slot_frame[slot], frame);
    atomic_store(&bridge->header->slot_send_ns[slot], send_ns);
    bridge->header->slot_meta[slot][0] = 0;
    if (metadata_xml) {
        snprintf(bridge->header->slot_meta[slot], sizeof(bridge->header->slot_meta[slot]), "%s", metadata_xml);
    }
    atomic_store_explicit(&bridge->header->slot_state[slot], PA_SLOT_READY, memory_order_release);
}

void pa_sender_bridge_owner_pulse(PASenderBridge *bridge) {
    if (bridge) {
        atomic_store(&bridge->header->owner_heartbeat_ns, (uint64_t)now_ns());
    }
}

uint64_t pa_sender_bridge_heartbeat_ns(const PASenderBridge *bridge) {
    return bridge ? atomic_load(&bridge->header->heartbeat_ns) : 0;
}
uint32_t pa_sender_bridge_inside_send(const PASenderBridge *bridge) {
    return bridge ? atomic_load(&bridge->header->inside_send) : 0;
}
uint64_t pa_sender_bridge_frames_sent(const PASenderBridge *bridge) {
    return bridge ? atomic_load(&bridge->header->frames_sent) : 0;
}
uint64_t pa_sender_bridge_frames_dropped(const PASenderBridge *bridge) {
    return bridge ? atomic_load(&bridge->header->frames_dropped) : 0;
}
int32_t pa_sender_bridge_connections(const PASenderBridge *bridge) {
    return bridge ? atomic_load(&bridge->header->connections) : 0;
}
void pa_sender_bridge_request_shutdown(PASenderBridge *bridge) {
    if (bridge) {
        atomic_store(&bridge->header->shutdown, 1);
    }
}

void pa_sender_bridge_reset_slots(PASenderBridge *bridge) {
    if (!bridge) return;
    atomic_store(&bridge->header->shutdown, 0);
    atomic_store(&bridge->header->inside_send, 0);
    for (int i = 0; i < PA_SLOT_COUNT; i++) {
        atomic_store(&bridge->header->slot_state[i], PA_SLOT_FREE);
    }
}

static int owner_is_stale(uint64_t owner_ns) {
    if (owner_ns == 0) {
        return 0;
    }
    int64_t age = now_ns() - (int64_t)owner_ns;
    return age > 2000000000LL;
}

int pa_ndi_sender_run(const char *shm_name) {
    pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0);
    if (!shm_name) {
        fprintf(stderr, "ndi-sender: missing shared memory name\n");
        return 2;
    }
    if (!pa_ndi_load(NULL)) {
        fprintf(stderr, "ndi-sender: %s\n", pa_ndi_last_error());
        return 1;
    }
    int fd = -1;
    void *mapped = NULL;
    size_t page = page_size();
    /* Map a first page so we can read slot_capacity, then remap the full region. */
    if (!map_shm(shm_name, page, 0, &fd, &mapped)) {
        fprintf(stderr, "ndi-sender: %s\n", pa_ndi_last_error());
        return 1;
    }
    SenderHeader *header = mapped;
    if (header->magic != PA_MAGIC_SEND) {
        fprintf(stderr, "ndi-sender: shared memory is not a sender bridge\n");
        munmap(mapped, page);
        close(fd);
        return 1;
    }
    size_t map_bytes = page + (size_t)PA_SLOT_COUNT * (size_t)header->slot_capacity;
    munmap(mapped, page);
    mapped = mmap(NULL, map_bytes, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (mapped == MAP_FAILED) {
        fprintf(stderr, "ndi-sender: remap failed\n");
        close(fd);
        return 1;
    }
    header = mapped;

    NDIlib_send_create_t create;
    memset(&create, 0, sizeof(create));
    create.p_ndi_name = header->source_name;
    create.p_groups = header->groups[0] ? header->groups : NULL;
    /* Pace in the compositor. Clocking inside the SDK would block this process on the network. */
    create.clock_video = false;
    create.clock_audio = false;
    NDIlib_send_instance_t sender = g_ndi.send_create(&create);
    if (!sender) {
        fprintf(stderr, "ndi-sender: NDIlib_send_create failed for %s\n", header->source_name);
        munmap(mapped, map_bytes);
        close(fd);
        return 1;
    }
    fprintf(stderr, "ndi-sender: publishing %s %ux%u\n", header->source_name, header->width, header->height);

    int inflight = -1;
    uint64_t sent_since_poll = 0;
    while (!atomic_load(&header->shutdown)) {
        atomic_store(&header->heartbeat_ns, (uint64_t)now_ns());
        if (owner_is_stale(atomic_load(&header->owner_heartbeat_ns))) {
            fprintf(stderr, "ndi-sender: owner heartbeat stopped, exiting\n");
            break;
        }

        int best = -1;
        uint64_t best_frame = 0;
        for (int i = 0; i < PA_SLOT_COUNT; i++) {
            if (atomic_load_explicit(&header->slot_state[i], memory_order_acquire) == PA_SLOT_READY) {
                uint64_t frame = atomic_load(&header->slot_frame[i]);
                if (best < 0 || frame >= best_frame) {
                    best = i;
                    best_frame = frame;
                }
            }
        }
        if (best < 0) {
            usleep(100);
            continue;
        }
        for (int i = 0; i < PA_SLOT_COUNT; i++) {
            if (i == best) {
                continue;
            }
            uint32_t expected = PA_SLOT_READY;
            if (atomic_compare_exchange_strong(&header->slot_state[i], &expected, PA_SLOT_FREE)) {
                atomic_fetch_add(&header->frames_dropped, 1);
            }
        }
        uint32_t expected = PA_SLOT_READY;
        if (!atomic_compare_exchange_strong(&header->slot_state[best], &expected, PA_SLOT_BUSY)) {
            continue;
        }

        NDIlib_video_frame_v2_t frame;
        memset(&frame, 0, sizeof(frame));
        frame.xres = (int)header->width;
        frame.yres = (int)header->height;
        frame.FourCC = (NDIlib_FourCC_video_type_e)header->fourcc;
        frame.frame_rate_N = (int)header->fps_n;
        frame.frame_rate_D = (int)header->fps_d;
        frame.picture_aspect_ratio = 0.0f;
        frame.frame_format_type = NDIlib_frame_format_type_progressive;
        frame.timecode = NDIlib_send_timecode_synthesize;
        frame.p_data = slot_base(header, header->slot_capacity, best);
        frame.line_stride_in_bytes = (int)header->stride;
        frame.p_metadata = header->slot_meta[best][0] ? header->slot_meta[best] : NULL;

        atomic_store(&header->inside_send, 1);
        atomic_store(&header->heartbeat_ns, (uint64_t)now_ns());
        g_ndi.send_video_async(sender, &frame);
        atomic_store(&header->inside_send, 0);
        atomic_store(&header->heartbeat_ns, (uint64_t)now_ns());
        atomic_fetch_add(&header->frames_sent, 1);
        sent_since_poll++;

        if (inflight >= 0) {
            atomic_store(&header->slot_state[inflight], PA_SLOT_FREE);
        }
        inflight = best;

        if (sent_since_poll >= 30) {
            atomic_store(&header->connections, g_ndi.send_connections(sender, 0));
            sent_since_poll = 0;
        }
    }

    g_ndi.send_video_async(sender, NULL);
    if (inflight >= 0) {
        atomic_store(&header->slot_state[inflight], PA_SLOT_FREE);
    }
    g_ndi.send_destroy(sender);
    munmap(mapped, map_bytes);
    close(fd);
    return 0;
}

PARecvBridge *pa_recv_bridge_open(const char *shm_name, uint32_t frame_capacity) {
    if (!shm_name || frame_capacity == 0) {
        set_error("receiver bridge missing name or capacity");
        return NULL;
    }
    size_t page = page_size();
    uint32_t capacity = (uint32_t)align_up(frame_capacity, page);
    size_t map_bytes = page + (size_t)PA_SLOT_COUNT * (size_t)capacity;
    PARecvBridge *bridge = calloc(1, sizeof(PARecvBridge));
    if (!bridge) {
        return NULL;
    }
    snprintf(bridge->shm_name, sizeof(bridge->shm_name), "%s", shm_name);
    void *mapped = NULL;
    if (!map_shm(shm_name, map_bytes, 1, &bridge->fd, &mapped)) {
        free(bridge);
        return NULL;
    }
    memset(mapped, 0, map_bytes);
    RecvHeader *header = mapped;
    header->magic = PA_MAGIC_RECV;
    header->version = 1;
    header->slot_capacity = capacity;
    header->frame_bytes = frame_capacity;
    atomic_store(&header->latest_slot, UINT32_MAX);
    atomic_store(&header->bandwidth, 100);
    atomic_store(&header->owner_heartbeat_ns, (uint64_t)now_ns());
    for (int i = 0; i < PA_SLOT_COUNT; i++) {
        atomic_store(&header->slot_state[i], PA_SLOT_FREE);
    }
    bridge->map_bytes = map_bytes;
    bridge->header = header;
    return bridge;
}

void pa_recv_bridge_close(PARecvBridge *bridge) {
    if (!bridge) {
        return;
    }
    if (bridge->header) {
        atomic_store(&bridge->header->shutdown, 1);
        munmap(bridge->header, bridge->map_bytes);
    }
    if (bridge->fd >= 0) {
        close(bridge->fd);
    }
    if (bridge->shm_name[0]) {
        shm_unlink(bridge->shm_name);
    }
    free(bridge);
}

const char *pa_recv_bridge_shm_name(const PARecvBridge *bridge) {
    return bridge ? bridge->shm_name : "";
}

void pa_recv_bridge_set_source(PARecvBridge *bridge, const char *name, const char *url) {
    if (!bridge) {
        return;
    }
    snprintf(bridge->header->source_name, sizeof(bridge->header->source_name), "%s", name ? name : "");
    snprintf(bridge->header->source_url, sizeof(bridge->header->source_url), "%s", url ? url : "");
    atomic_fetch_add(&bridge->header->source_generation, 1);
}

void pa_recv_bridge_set_bandwidth(PARecvBridge *bridge, int32_t bandwidth) {
    if (!bridge) return;
    atomic_store(&bridge->header->bandwidth, bandwidth == 0 ? 0 : 100);
    atomic_fetch_add(&bridge->header->source_generation, 1);
}

void pa_recv_bridge_format(const PARecvBridge *bridge, uint32_t *width, uint32_t *height, uint32_t *fourcc) {
    if (!bridge) return;
    if (width) *width = bridge->header->width;
    if (height) *height = bridge->header->height;
    if (fourcc) *fourcc = bridge->header->fourcc;
}

void pa_recv_bridge_owner_pulse(PARecvBridge *bridge) {
    if (bridge) {
        atomic_store(&bridge->header->owner_heartbeat_ns, (uint64_t)now_ns());
    }
}
void pa_recv_bridge_request_shutdown(PARecvBridge *bridge) {
    if (bridge) {
        atomic_store(&bridge->header->shutdown, 1);
    }
}

int pa_recv_bridge_acquire_latest(
    PARecvBridge *bridge,
    uint64_t *frame,
    int64_t *send_ns,
    int64_t *recv_ns,
    uint32_t *fourcc,
    uint32_t *width,
    uint32_t *height,
    uint32_t *stride
) {
    if (!bridge) {
        return -1;
    }
    uint32_t latest = atomic_load(&bridge->header->latest_slot);
    if (latest >= PA_SLOT_COUNT) {
        return -1;
    }
    uint32_t expected = PA_SLOT_READY;
    if (!atomic_compare_exchange_strong(&bridge->header->slot_state[latest], &expected, PA_SLOT_BUSY)) {
        return -1;
    }
    if (frame) *frame = atomic_load(&bridge->header->slot_frame[latest]);
    if (send_ns) *send_ns = atomic_load(&bridge->header->slot_send_ns[latest]);
    if (recv_ns) *recv_ns = atomic_load(&bridge->header->slot_recv_ns[latest]);
    if (fourcc) *fourcc = bridge->header->fourcc;
    if (width) *width = bridge->header->width;
    if (height) *height = bridge->header->height;
    if (stride) *stride = bridge->header->stride;
    for (uint32_t i = 0; i < PA_SLOT_COUNT; i++) {
        if (i == latest) continue;
        uint32_t ready = PA_SLOT_READY;
        if (atomic_compare_exchange_strong(&bridge->header->slot_state[i], &ready, PA_SLOT_FREE)) {
            atomic_fetch_add(&bridge->header->frames_dropped, 1);
        }
    }
    return (int)latest;
}

void *pa_recv_bridge_slot_ptr(PARecvBridge *bridge, int slot) {
    if (!bridge || slot < 0 || slot >= PA_SLOT_COUNT) {
        return NULL;
    }
    return slot_base(bridge->header, bridge->header->slot_capacity, slot);
}

void pa_recv_bridge_release(PARecvBridge *bridge, int slot) {
    if (!bridge || slot < 0 || slot >= PA_SLOT_COUNT) {
        return;
    }
    atomic_store(&bridge->header->slot_state[slot], PA_SLOT_FREE);
}

uint64_t pa_recv_bridge_heartbeat_ns(const PARecvBridge *bridge) {
    return bridge ? atomic_load(&bridge->header->heartbeat_ns) : 0;
}
uint32_t pa_recv_bridge_inside_recv(const PARecvBridge *bridge) {
    return bridge ? atomic_load(&bridge->header->inside_recv) : 0;
}
uint64_t pa_recv_bridge_frames_received(const PARecvBridge *bridge) {
    return bridge ? atomic_load(&bridge->header->frames_received) : 0;
}
uint64_t pa_recv_bridge_frames_dropped(const PARecvBridge *bridge) {
    return bridge ? atomic_load(&bridge->header->frames_dropped) : 0;
}
int32_t pa_recv_bridge_connected(const PARecvBridge *bridge) {
    return bridge ? atomic_load(&bridge->header->connected) : 0;
}
uint32_t pa_recv_bridge_frame_bytes(const PARecvBridge *bridge) {
    return bridge ? bridge->header->slot_capacity : 0;
}

void pa_recv_bridge_reset_slots(PARecvBridge *bridge) {
    if (!bridge) return;
    atomic_store(&bridge->header->shutdown, 0);
    atomic_store(&bridge->header->inside_recv, 0);
    atomic_store(&bridge->header->latest_slot, UINT32_MAX);
    for (int i = 0; i < PA_SLOT_COUNT; i++) {
        atomic_store(&bridge->header->slot_state[i], PA_SLOT_FREE);
    }
}

static int parse_attr_u64(const char *xml, const char *key, uint64_t *out) {
    if (!xml || !key || !out) return 0;
    char pattern[64];
    snprintf(pattern, sizeof(pattern), "%s=\"", key);
    const char *found = strstr(xml, pattern);
    if (!found) return 0;
    found += strlen(pattern);
    char *end = NULL;
    unsigned long long value = strtoull(found, &end, 10);
    if (end == found) return 0;
    *out = (uint64_t)value;
    return 1;
}

static size_t video_payload_bytes(const NDIlib_video_frame_v2_t *frame) {
    if (!frame || frame->xres <= 0 || frame->yres <= 0) return 0;
    if (frame->xres > 8192 || frame->yres > 8192) return 0;
    int stride = frame->line_stride_in_bytes;
    if (stride <= 0) {
        stride = frame->xres * 2;
    }
    /* A remote sender can claim a stride that does not fit the frame it delivered. */
    if (stride > frame->xres * 8) return 0;
    size_t bytes = (size_t)stride * (size_t)frame->yres;
    if (frame->FourCC == NDIlib_FourCC_video_type_UYVA) {
        bytes += (size_t)frame->xres * (size_t)frame->yres;
    } else if (frame->FourCC == NDIlib_FourCC_video_type_BGRA || frame->FourCC == NDIlib_FourCC_video_type_RGBA) {
        int row = frame->line_stride_in_bytes > 0 ? frame->line_stride_in_bytes : frame->xres * 4;
        bytes = (size_t)row * (size_t)frame->yres;
    }
    return bytes;
}

int pa_ndi_receiver_run(const char *shm_name) {
    pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0);
    if (!shm_name) {
        fprintf(stderr, "ndi-receiver: missing shared memory name\n");
        return 2;
    }
    if (!pa_ndi_load(NULL)) {
        fprintf(stderr, "ndi-receiver: %s\n", pa_ndi_last_error());
        return 1;
    }
    size_t page = page_size();
    int fd = -1;
    void *mapped = NULL;
    if (!map_shm(shm_name, page, 0, &fd, &mapped)) {
        fprintf(stderr, "ndi-receiver: %s\n", pa_ndi_last_error());
        return 1;
    }
    RecvHeader *header = mapped;
    if (header->magic != PA_MAGIC_RECV) {
        fprintf(stderr, "ndi-receiver: shared memory is not a receiver bridge\n");
        munmap(mapped, page);
        close(fd);
        return 1;
    }
    size_t map_bytes = page + (size_t)PA_SLOT_COUNT * (size_t)header->slot_capacity;
    munmap(mapped, page);
    mapped = mmap(NULL, map_bytes, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
    if (mapped == MAP_FAILED) {
        fprintf(stderr, "ndi-receiver: remap failed\n");
        close(fd);
        return 1;
    }
    header = mapped;

    NDIlib_recv_instance_t recv = NULL;
    uint32_t applied_generation = UINT32_MAX;
    int32_t applied_bandwidth = -1;
    char applied_name[256];
    applied_name[0] = 0;

    while (!atomic_load(&header->shutdown)) {
        atomic_store(&header->heartbeat_ns, (uint64_t)now_ns());
        if (owner_is_stale(atomic_load(&header->owner_heartbeat_ns))) {
            fprintf(stderr, "ndi-receiver: owner heartbeat stopped, exiting\n");
            break;
        }
        uint32_t generation = atomic_load(&header->source_generation);
        int32_t want_bandwidth = atomic_load(&header->bandwidth);
        if (want_bandwidth != 0) want_bandwidth = 100;
        /* Generation is published after the name is written. Comparing the string here races that write. */
        if (!recv || generation != applied_generation || want_bandwidth != applied_bandwidth) {
            if (recv) {
                g_ndi.recv_destroy(recv);
                recv = NULL;
            }
            if (header->source_name[0] == 0) {
                usleep(20000);
                continue;
            }
            NDIlib_recv_create_v3_t create;
            memset(&create, 0, sizeof(create));
            create.source_to_connect_to.p_ndi_name = header->source_name;
            create.source_to_connect_to.p_url_address = header->source_url[0] ? header->source_url : NULL;
            create.color_format = NDIlib_recv_color_format_fastest;
            create.bandwidth = want_bandwidth == 0 ? NDIlib_recv_bandwidth_lowest : NDIlib_recv_bandwidth_highest;
            create.allow_video_fields = false;
            create.p_ndi_recv_name = "PresentationApp";
            recv = g_ndi.recv_create(&create);
            if (!recv) {
                snprintf(header->last_error, sizeof(header->last_error), "NDIlib_recv_create_v3 failed");
                usleep(200000);
                continue;
            }
            if (g_ndi.recv_set_delay) {
                g_ndi.recv_set_delay(recv, 0);
            }
            applied_generation = generation;
            applied_bandwidth = want_bandwidth;
            snprintf(applied_name, sizeof(applied_name), "%s", header->source_name);
            fprintf(stderr, "ndi-receiver: connecting to %s\n", applied_name);
        }

        NDIlib_video_frame_v2_t video;
        memset(&video, 0, sizeof(video));
        atomic_store(&header->inside_recv, 1);
        NDIlib_frame_type_e kind = g_ndi.recv_capture(recv, &video, NULL, NULL, 8);
        atomic_store(&header->inside_recv, 0);
        atomic_store(&header->heartbeat_ns, (uint64_t)now_ns());
        if (kind == NDIlib_frame_type_none || kind == NDIlib_frame_type_error) {
            continue;
        }
        if (kind != NDIlib_frame_type_video) {
            continue;
        }
        /* The SDK can queue more than one frame. Copy only the newest so the compositor is not a frame behind. */
        if (g_ndi.recv_queue) {
            for (int extra = 0; extra < 32; extra++) {
                NDIlib_recv_queue_t queued;
                memset(&queued, 0, sizeof(queued));
                g_ndi.recv_queue(recv, &queued);
                if (queued.video_frames <= 0) {
                    break;
                }
                NDIlib_video_frame_v2_t newer;
                memset(&newer, 0, sizeof(newer));
                NDIlib_frame_type_e next = g_ndi.recv_capture(recv, &newer, NULL, NULL, 0);
                if (next != NDIlib_frame_type_video) {
                    break;
                }
                g_ndi.recv_free_video(recv, &video);
                video = newer;
            }
        }
        atomic_store(&header->connected, 1);
        size_t payload = video_payload_bytes(&video);
        if (payload == 0 || payload > header->slot_capacity || !video.p_data) {
            g_ndi.recv_free_video(recv, &video);
            atomic_fetch_add(&header->frames_dropped, 1);
            continue;
        }
        int slot = -1;
        for (int i = 0; i < PA_SLOT_COUNT; i++) {
            uint32_t expected = PA_SLOT_FREE;
            if (atomic_compare_exchange_strong(&header->slot_state[i], &expected, PA_SLOT_WRITING)) {
                slot = i;
                break;
            }
        }
        if (slot < 0) {
            /* The parent may have paused. Reuse a published slot so the receiver cannot stall. */
            for (int i = 0; i < PA_SLOT_COUNT; i++) {
                uint32_t expected = PA_SLOT_READY;
                if (atomic_compare_exchange_strong(&header->slot_state[i], &expected, PA_SLOT_WRITING)) {
                    slot = i;
                    atomic_fetch_add(&header->frames_dropped, 1);
                    break;
                }
            }
        }
        if (slot < 0) {
            g_ndi.recv_free_video(recv, &video);
            atomic_fetch_add(&header->frames_dropped, 1);
            continue;
        }
        memcpy(slot_base(header, header->slot_capacity, slot), video.p_data, payload);
        uint64_t frame_number = 0;
        uint64_t send_ns = 0;
        parse_attr_u64(video.p_metadata, "frame", &frame_number);
        parse_attr_u64(video.p_metadata, "send_ns", &send_ns);
        header->width = (uint32_t)video.xres;
        header->height = (uint32_t)video.yres;
        header->stride = (uint32_t)(video.line_stride_in_bytes > 0 ? video.line_stride_in_bytes : video.xres * 2);
        header->fourcc = (uint32_t)video.FourCC;
        header->frame_bytes = (uint32_t)payload;
        atomic_store(&header->slot_frame[slot], frame_number);
        atomic_store(&header->slot_send_ns[slot], (int64_t)send_ns);
        atomic_store(&header->slot_recv_ns[slot], now_ns());
        g_ndi.recv_free_video(recv, &video);
        atomic_store_explicit(&header->slot_state[slot], PA_SLOT_READY, memory_order_release);
        atomic_store(&header->latest_slot, (uint32_t)slot);
        atomic_fetch_add(&header->frames_received, 1);

        NDIlib_recv_performance_t total, dropped;
        memset(&total, 0, sizeof(total));
        memset(&dropped, 0, sizeof(dropped));
        g_ndi.recv_perf(recv, &total, &dropped);
        if (dropped.video_frames > 0) {
            atomic_store(&header->frames_dropped, (uint64_t)dropped.video_frames);
        }
    }

    if (recv) {
        g_ndi.recv_destroy(recv);
    }
    munmap(mapped, map_bytes);
    close(fd);
    return 0;
}

typedef struct TestJob {
    char name[512];
    char url[512];
    char query[128];
    int seconds;
    int found;
    int64_t frames;
    int64_t gaps;
    int64_t ndi_dropped;
    int64_t last_frame_number;
    int have_frame_number;
    double fps;
    double latency_sum_ms;
    double latency_max_ms;
    int latency_samples;
    int width;
    int height;
    uint32_t fourcc;
    int sample_y;
    int sample_a;
    int have_sample;
    char error[256];
} TestJob;

static int name_matches(const char *ndi_name, const char *query) {
    if (!ndi_name || !query || !query[0]) return 0;
    if (strcmp(ndi_name, query) == 0) return 1;
    char wrapped[160];
    snprintf(wrapped, sizeof(wrapped), "(%s)", query);
    return strstr(ndi_name, wrapped) != NULL;
}

static void *test_thread(void *arg) {
    TestJob *job = arg;
    pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0);
    if (!job->found) {
        snprintf(job->error, sizeof(job->error), "source not found");
        return NULL;
    }
    NDIlib_recv_create_v3_t create;
    memset(&create, 0, sizeof(create));
    create.source_to_connect_to.p_ndi_name = job->name;
    create.source_to_connect_to.p_url_address = job->url[0] ? job->url : NULL;
    create.color_format = NDIlib_recv_color_format_fastest;
    create.bandwidth = NDIlib_recv_bandwidth_highest;
    create.allow_video_fields = false;
    create.p_ndi_recv_name = "PresentationApp Receive Test";
    NDIlib_recv_instance_t recv = g_ndi.recv_create(&create);
    if (!recv) {
        snprintf(job->error, sizeof(job->error), "recv create failed");
        return NULL;
    }
    if (g_ndi.recv_set_delay) {
        g_ndi.recv_set_delay(recv, 0);
    }
    int64_t started = 0;
    int64_t wait_origin = now_ns();
    int64_t deadline_ns = (int64_t)job->seconds * 1000000000LL;
    while (1) {
        NDIlib_video_frame_v2_t video;
        memset(&video, 0, sizeof(video));
        NDIlib_frame_type_e kind = g_ndi.recv_capture(recv, &video, NULL, NULL, 500);
        if (kind == NDIlib_frame_type_video) {
            int64_t t = now_ns();
            if (started == 0) {
                started = t;
            }
            job->frames++;
            job->width = video.xres;
            job->height = video.yres;
            job->fourcc = (uint32_t)video.FourCC;
            if (job->frames == 20 && video.p_data && video.xres > 0 && video.yres > 0) {
                int stride = video.line_stride_in_bytes > 0 ? video.line_stride_in_bytes : video.xres * 2;
                int cx = video.xres / 2;
                int cy = video.yres / 2;
                int pair = cx / 2;
                size_t yuv_bytes = (size_t)stride * (size_t)video.yres;
                size_t offset = (size_t)cy * (size_t)stride + (size_t)pair * 4u;
                int y_index = (cx & 1) ? 3 : 1;
                if (offset + 4 <= yuv_bytes) {
                    job->sample_y = video.p_data[offset + (size_t)y_index];
                    job->sample_a = 255;
                    if (video.FourCC == NDIlib_FourCC_video_type_UYVA) {
                        size_t alpha_index = (size_t)cy * (size_t)video.xres + (size_t)cx;
                        size_t alpha_bytes = (size_t)video.xres * (size_t)video.yres;
                        if (alpha_index < alpha_bytes) {
                            const uint8_t *alpha = video.p_data + yuv_bytes;
                            job->sample_a = alpha[alpha_index];
                        }
                    }
                    job->have_sample = 1;
                }
            }
            uint64_t frame_number = 0;
            uint64_t send_ns = 0;
            if (parse_attr_u64(video.p_metadata, "frame", &frame_number)) {
                if (job->have_frame_number && frame_number > job->last_frame_number + 1) {
                    job->gaps += (int64_t)(frame_number - job->last_frame_number - 1);
                }
                job->last_frame_number = (int64_t)frame_number;
                job->have_frame_number = 1;
            }
            if (parse_attr_u64(video.p_metadata, "send_ns", &send_ns) && send_ns > 0) {
                double ms = (double)(t - (int64_t)send_ns) / 1.0e6;
                if (ms >= 0 && ms < 5000) {
                    job->latency_sum_ms += ms;
                    if (ms > job->latency_max_ms) job->latency_max_ms = ms;
                    job->latency_samples++;
                }
            }
            g_ndi.recv_free_video(recv, &video);
            if (t - started >= deadline_ns) {
                break;
            }
        } else if (kind == NDIlib_frame_type_error) {
            snprintf(job->error, sizeof(job->error), "receive error");
            break;
        } else if (started != 0 && now_ns() - started >= deadline_ns) {
            break;
        } else if (started == 0 && now_ns() - wait_origin > 20000000000LL) {
            snprintf(job->error, sizeof(job->error), "timed out waiting for video");
            break;
        }
    }
    NDIlib_recv_performance_t total, dropped;
    memset(&total, 0, sizeof(total));
    memset(&dropped, 0, sizeof(dropped));
    g_ndi.recv_perf(recv, &total, &dropped);
    job->ndi_dropped = dropped.video_frames;
    double elapsed = started ? (double)(now_ns() - started) / 1.0e9 : 0;
    job->fps = elapsed > 0 ? (double)job->frames / elapsed : 0;
    g_ndi.recv_destroy(recv);
    return NULL;
}

static const char *fourcc_string(uint32_t fourcc, char out[5]) {
    out[0] = (char)(fourcc & 0xff);
    out[1] = (char)((fourcc >> 8) & 0xff);
    out[2] = (char)((fourcc >> 16) & 0xff);
    out[3] = (char)((fourcc >> 24) & 0xff);
    out[4] = 0;
    for (int i = 0; i < 4; i++) {
        if (out[i] < 32 || out[i] > 126) out[i] = '?';
    }
    return out;
}

int pa_ndi_receive_test(const PAReceiveTestRequest *request) {
    if (!request || !request->source_a || !request->source_b || request->seconds <= 0) {
        fprintf(stderr, "receive test: missing arguments\n");
        return 2;
    }
    if (!pa_ndi_load(NULL)) {
        fprintf(stderr, "receive test: %s\n", pa_ndi_last_error());
        return 1;
    }
    fprintf(stderr, "receive test: NDI %s, looking for \"%s\" and \"%s\" for %d s\n",
            pa_ndi_version(), request->source_a, request->source_b, request->seconds);

    TestJob jobs[2];
    memset(jobs, 0, sizeof(jobs));
    snprintf(jobs[0].query, sizeof(jobs[0].query), "%s", request->source_a);
    snprintf(jobs[1].query, sizeof(jobs[1].query), "%s", request->source_b);
    jobs[0].seconds = request->seconds;
    jobs[1].seconds = request->seconds;

    PAFinder *finder = pa_ndi_finder_create();
    if (!finder) {
        fprintf(stderr, "receive test: %s\n", pa_ndi_last_error());
        return 1;
    }
    int64_t search_deadline = now_ns() + 20000000000LL;
    while (now_ns() < search_deadline && (!jobs[0].found || !jobs[1].found)) {
        PASourceInfo sources[64];
        int count = pa_ndi_finder_poll(finder, sources, 64, 400);
        for (int i = 0; i < count; i++) {
            for (int j = 0; j < 2; j++) {
                if (!jobs[j].found && name_matches(sources[i].name, jobs[j].query)) {
                    snprintf(jobs[j].name, sizeof(jobs[j].name), "%s", sources[i].name);
                    snprintf(jobs[j].url, sizeof(jobs[j].url), "%s", sources[i].url);
                    jobs[j].found = 1;
                    fprintf(stderr, "receive test: found %s\n", jobs[j].name);
                }
            }
        }
    }
    pa_ndi_finder_destroy(finder);

    pthread_t threads[2];
    for (int i = 0; i < 2; i++) {
        pthread_create(&threads[i], NULL, test_thread, &jobs[i]);
    }
    for (int i = 0; i < 2; i++) {
        pthread_join(threads[i], NULL);
    }

    FILE *out = request->json_path ? fopen(request->json_path, "w") : stdout;
    if (!out) {
        fprintf(stderr, "receive test: could not write %s\n", request->json_path);
        return 1;
    }
    fprintf(out, "{\n  \"seconds\": %d,\n  \"ndi_version\": \"%s\",\n  \"sources\": [\n", request->seconds, pa_ndi_version());
    int ok = 1;
    for (int i = 0; i < 2; i++) {
        char fcc[5];
        fourcc_string(jobs[i].fourcc, fcc);
        double avg_latency = jobs[i].latency_samples ? jobs[i].latency_sum_ms / (double)jobs[i].latency_samples : 0;
        fprintf(out,
                "    {\"query\": \"%s\", \"name\": \"%s\", \"found\": %s, \"frames\": %lld, \"fps\": %.3f, \"metadata_gaps\": %lld, \"ndi_dropped\": %lld, \"width\": %d, \"height\": %d, \"fourcc\": \"%s\", \"sample_y\": %d, \"sample_a\": %d, \"latency_ms_avg\": %.3f, \"latency_ms_max\": %.3f, \"error\": \"%s\"}%s\n",
                jobs[i].query,
                jobs[i].name,
                jobs[i].found ? "true" : "false",
                (long long)jobs[i].frames,
                jobs[i].fps,
                (long long)jobs[i].gaps,
                (long long)jobs[i].ndi_dropped,
                jobs[i].width,
                jobs[i].height,
                fcc,
                jobs[i].have_sample ? jobs[i].sample_y : -1,
                jobs[i].have_sample ? jobs[i].sample_a : -1,
                avg_latency,
                jobs[i].latency_max_ms,
                jobs[i].error,
                i == 0 ? "," : "");
        fprintf(stderr, "receive test: %s fps=%.2f frames=%lld gaps=%lld ndi_dropped=%lld latency_avg=%.2f ms\n",
                jobs[i].query, jobs[i].fps, (long long)jobs[i].frames, (long long)jobs[i].gaps,
                (long long)jobs[i].ndi_dropped, avg_latency);
        if (!jobs[i].found || jobs[i].frames < request->seconds * 45 || jobs[i].fps < 55.0) {
            ok = 0;
        }
    }
    fprintf(out, "  ],\n  \"pass\": %s\n}\n", ok ? "true" : "false");
    if (out != stdout) {
        fclose(out);
    }
    return ok ? 0 : 1;
}

enum { kProbeWidth = 1920, kProbeHeight = 1080, kProbeBits = 24, kProbeBlock = 20 };

static void fill_uyvy_block(uint8_t *base, int stride, int x, int y, int w, int h, int luma) {
    int x0 = x & ~1;
    int x1 = (x + w + 1) & ~1;
    if (x1 > kProbeWidth) x1 = kProbeWidth;
    for (int row = y; row < y + h && row < kProbeHeight; row++) {
        uint8_t *line = base + (size_t)row * (size_t)stride;
        for (int px = x0; px < x1; px += 2) {
            uint8_t *pair = line + (size_t)px * 2u;
            pair[0] = 128;
            pair[1] = (uint8_t)luma;
            pair[2] = 128;
            pair[3] = (uint8_t)luma;
        }
    }
}

static void stamp_frame_number(uint8_t *base, int stride, uint32_t frame) {
    int blocks = 2 + kProbeBits;
    int origin = (kProbeWidth - blocks * kProbeBlock) / 2;
    origin &= ~1;
    fill_uyvy_block(base, stride, origin, 40, kProbeBlock, 12, 235);
    fill_uyvy_block(base, stride, origin + kProbeBlock, 40, kProbeBlock, 12, 16);
    for (int bit = 0; bit < kProbeBits; bit++) {
        int luma = (frame & (1u << bit)) ? 235 : 16;
        fill_uyvy_block(base, stride, origin + (2 + bit) * kProbeBlock, 40, kProbeBlock, 12, luma);
    }
}

static int read_luma(const uint8_t *base, int stride, int width, int x, int y) {
    if (x < 0 || y < 0 || x >= width) return 0;
    int pair = x & ~1;
    const uint8_t *p = base + (size_t)y * (size_t)stride + (size_t)pair * 2u;
    return (x & 1) ? p[3] : p[1];
}

static int decode_frame_number(const uint8_t *base, int stride, int width, int height) {
    if (width < 640 || height < 80) return -1;
    int blocks = 2 + kProbeBits;
    int origin = (width - blocks * kProbeBlock) / 2;
    int y = 46;
    if (y >= height) return -1;
    int syncWhite = read_luma(base, stride, width, origin + kProbeBlock / 2, y);
    int syncBlack = read_luma(base, stride, width, origin + kProbeBlock + kProbeBlock / 2, y);
    if (syncWhite < 140 || syncBlack > 80) return -1;
    uint32_t frame = 0;
    for (int bit = 0; bit < kProbeBits; bit++) {
        int sample = read_luma(base, stride, width, origin + (2 + bit) * kProbeBlock + kProbeBlock / 2, y);
        if (sample > 128) frame |= (1u << bit);
    }
    return (int)frame;
}

typedef struct ProbeSend {
    NDIlib_send_instance_t sender;
    _Atomic int running;
    _Atomic uint64_t sent;
} ProbeSend;

static void *probe_send_thread(void *arg) {
    ProbeSend *job = arg;
    pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0);
    int stride = kProbeWidth * 2;
    size_t bytes = (size_t)stride * (size_t)kProbeHeight;
    uint8_t *buffers[2];
    buffers[0] = calloc(1, bytes);
    buffers[1] = calloc(1, bytes);
    if (!buffers[0] || !buffers[1]) {
        free(buffers[0]);
        free(buffers[1]);
        atomic_store(&job->running, 0);
        return NULL;
    }
    for (int i = 0; i < 2; i++) {
        memset(buffers[i], 128, bytes);
        for (size_t y = 0; y < kProbeHeight; y++) {
            uint8_t *row = buffers[i] + y * (size_t)stride;
            for (int x = 0; x < kProbeWidth; x += 2) {
                row[x * 2 + 1] = 40;
                row[x * 2 + 3] = 40;
            }
        }
    }
    uint64_t frame = 0;
    int which = 0;
    uint64_t start = mach_absolute_time();
    mach_timebase_info_data_t timebase;
    mach_timebase_info(&timebase);
    uint64_t tick = 1000000000ull / 60ull * (uint64_t)timebase.denom / (uint64_t)timebase.numer;
    while (atomic_load(&job->running)) {
        uint8_t *plane = buffers[which];
        stamp_frame_number(plane, stride, (uint32_t)frame);
        char meta[128];
        int64_t send_ns = now_ns();
        snprintf(meta, sizeof(meta), "<presentationapp frame=\"%llu\" send_ns=\"%lld\"/>", (unsigned long long)frame, (long long)send_ns);
        NDIlib_video_frame_v2_t video;
        memset(&video, 0, sizeof(video));
        video.xres = kProbeWidth;
        video.yres = kProbeHeight;
        video.FourCC = NDIlib_FourCC_video_type_UYVY;
        video.frame_rate_N = 60;
        video.frame_rate_D = 1;
        video.frame_format_type = NDIlib_frame_format_type_progressive;
        video.timecode = NDIlib_send_timecode_synthesize;
        video.p_data = plane;
        video.line_stride_in_bytes = stride;
        video.p_metadata = meta;
        g_ndi.send_video_async(job->sender, &video);
        atomic_store(&job->sent, frame);
        frame++;
        which ^= 1;
        uint64_t due = start + frame * tick;
        uint64_t now = mach_absolute_time();
        if (due > now) mach_wait_until(due);
    }
    g_ndi.send_video_async(job->sender, NULL);
    free(buffers[0]);
    free(buffers[1]);
    return NULL;
}

int pa_ndi_latency_probe(const char *output_query, int seconds, const char *json_path) {
    if (!output_query || seconds <= 0) return 2;
    if (!pa_ndi_load(NULL)) {
        fprintf(stderr, "latency probe: %s\n", pa_ndi_last_error());
        return 1;
    }
    NDIlib_send_create_t create;
    memset(&create, 0, sizeof(create));
    create.p_ndi_name = "Latency Probe";
    create.clock_video = false;
    create.clock_audio = false;
    NDIlib_send_instance_t sender = g_ndi.send_create(&create);
    if (!sender) {
        fprintf(stderr, "latency probe: could not create the test sender\n");
        return 1;
    }
    ProbeSend job;
    job.sender = sender;
    atomic_store(&job.running, 1);
    atomic_store(&job.sent, 0);
    pthread_t thread;
    pthread_create(&thread, NULL, probe_send_thread, &job);
    fprintf(stderr, "latency probe: sending Latency Probe, looking for \"%s\"\n", output_query);

    char name[512] = {0};
    char url[512] = {0};
    int found = 0;
    PAFinder *finder = pa_ndi_finder_create();
    int64_t search_deadline = now_ns() + 20000000000LL;
    while (finder && now_ns() < search_deadline && !found) {
        PASourceInfo sources[64];
        int count = pa_ndi_finder_poll(finder, sources, 64, 300);
        for (int i = 0; i < count; i++) {
            if (name_matches(sources[i].name, output_query)) {
                snprintf(name, sizeof(name), "%s", sources[i].name);
                snprintf(url, sizeof(url), "%s", sources[i].url);
                found = 1;
                fprintf(stderr, "latency probe: measuring %s\n", name);
                break;
            }
        }
    }
    if (finder) pa_ndi_finder_destroy(finder);

    int samples[4096];
    int sample_count = 0;
    int64_t frames = 0;
    int64_t gaps = 0;
    int64_t last_number = -1;
    int64_t ndi_dropped = 0;
    int width = 0;
    int height = 0;
    uint32_t fourcc = 0;
    char error[160] = {0};
    int64_t started = 0;
    if (!found) {
        snprintf(error, sizeof(error), "output not found");
    } else {
        NDIlib_recv_create_v3_t recv_create;
        memset(&recv_create, 0, sizeof(recv_create));
        recv_create.source_to_connect_to.p_ndi_name = name;
        recv_create.source_to_connect_to.p_url_address = url[0] ? url : NULL;
        recv_create.color_format = NDIlib_recv_color_format_fastest;
        recv_create.bandwidth = NDIlib_recv_bandwidth_highest;
        recv_create.allow_video_fields = false;
        recv_create.p_ndi_recv_name = "Latency Probe Meter";
        NDIlib_recv_instance_t recv = g_ndi.recv_create(&recv_create);
        if (!recv) {
            snprintf(error, sizeof(error), "recv create failed");
        } else {
            if (g_ndi.recv_set_delay) g_ndi.recv_set_delay(recv, 0);
            int64_t deadline = (int64_t)seconds * 1000000000LL;
            int64_t wait_origin = now_ns();
            while (1) {
                NDIlib_video_frame_v2_t video;
                memset(&video, 0, sizeof(video));
                NDIlib_frame_type_e kind = g_ndi.recv_capture(recv, &video, NULL, NULL, 200);
                int64_t now = now_ns();
                if (kind == NDIlib_frame_type_video) {
                    width = video.xres;
                    height = video.yres;
                    fourcc = (uint32_t)video.FourCC;
                    int decoded = -1;
                    if (video.p_data) {
                        int stride = video.line_stride_in_bytes > 0 ? video.line_stride_in_bytes : video.xres * 2;
                        if (video.FourCC == NDIlib_FourCC_video_type_UYVY || video.FourCC == NDIlib_FourCC_video_type_UYVA) {
                            decoded = decode_frame_number(video.p_data, stride, video.xres, video.yres);
                        }
                    }
                    uint64_t meta_frame = 0;
                    if (decoded < 0 && parse_attr_u64(video.p_metadata, "input_frame", &meta_frame) && meta_frame > 0) {
                        decoded = (int)meta_frame;
                    }
                    if (decoded >= 0) {
                        if (started == 0) started = now;
                        frames++;
                        uint64_t sent_now = atomic_load(&job.sent);
                        if (sample_count < 4096) {
                            int behind = (int)sent_now - decoded;
                            if (behind < 0) behind = 0;
                            samples[sample_count++] = behind;
                        }
                        if (last_number >= 0 && decoded > last_number + 1) {
                            gaps += decoded - last_number - 1;
                        }
                        last_number = decoded;
                    }
                    g_ndi.recv_free_video(recv, &video);
                    if (started != 0 && now - started >= deadline) break;
                    if (started == 0 && now - wait_origin > 25000000000LL) {
                        snprintf(error, sizeof(error), "timed out waiting for the frame counter");
                        break;
                    }
                } else if (started != 0 && now - started >= deadline) {
                    break;
                } else if (started == 0 && now - wait_origin > 25000000000LL) {
                    snprintf(error, sizeof(error), "timed out waiting for video");
                    break;
                }
            }
            NDIlib_recv_performance_t total, dropped;
            memset(&total, 0, sizeof(total));
            memset(&dropped, 0, sizeof(dropped));
            g_ndi.recv_perf(recv, &total, &dropped);
            ndi_dropped = dropped.video_frames;
            g_ndi.recv_destroy(recv);
            if (started != 0) {
                /* Freeze the window before tearing the sender down. */
                started = now_ns() - started;
            }
        }
    }
    atomic_store(&job.running, 0);
    pthread_join(thread, NULL);
    g_ndi.send_destroy(sender);

    int median = 0;
    int maximum = 0;
    if (sample_count > 0) {
        int sorted[4096];
        memcpy(sorted, samples, sizeof(int) * (size_t)sample_count);
        for (int i = 1; i < sample_count; i++) {
            int value = sorted[i];
            int j = i;
            while (j > 0 && sorted[j - 1] > value) {
                sorted[j] = sorted[j - 1];
                j--;
            }
            sorted[j] = value;
        }
        median = sorted[sample_count / 2];
        maximum = sorted[sample_count - 1];
    }
    double elapsed = started ? (double)started / 1.0e9 : 0;
    double fps = elapsed > 0 ? (double)frames / elapsed : 0;
    char fcc[5];
    fourcc_string(fourcc, fcc);
    int pass = found && sample_count > 30 && median <= 1 && fps >= 55.0 && ndi_dropped == 0;
    FILE *out = json_path ? fopen(json_path, "w") : stdout;
    if (!out) out = stderr;
    fprintf(out,
            "{\"output\":\"%s\",\"found\":%s,\"frames\":%lld,\"fps\":%.3f,\"decoded\":%d,\"gaps\":%lld,\"ndi_dropped\":%lld,\"latency_frames_median\":%d,\"latency_frames_max\":%d,\"width\":%d,\"height\":%d,\"fourcc\":\"%s\",\"error\":\"%s\",\"pass\":%s}\n",
            name, found ? "true" : "false", (long long)frames, fps, sample_count, (long long)gaps,
            (long long)ndi_dropped, median, maximum, width, height, fcc, error, pass ? "true" : "false");
    if (out != stdout && out != stderr) fclose(out);
    fprintf(stderr, "latency probe: fps=%.2f median=%d max=%d drops=%lld pass=%s\n", fps, median, maximum, (long long)ndi_dropped, pass ? "true" : "false");
    return pass ? 0 : 1;
}
