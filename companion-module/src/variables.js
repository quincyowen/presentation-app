// Stub for the PC worker: replace the function bodies. The API below is final.
export function variableValues(live, transport) {
    const l = live ?? {};
    const t = transport ?? {};
    const num = (v) => (typeof v === 'number' ? v : 0);

    return {
        live_title: l.live?.title || '',
        live_section: l.live?.section || '',
        live_index: num(l.liveIndex),
        preview_index: num(l.previewIndex),
        slide_count: num(l.slideCount),
        service: l.service || '',
        track_section: t.section || '',
        track_queued: t.queued || '',
        track_playing: t.playing === true ? 'yes' : 'no'
    };
}
