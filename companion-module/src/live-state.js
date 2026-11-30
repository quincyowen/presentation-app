// Stub for the PC worker: replace the function bodies. The API below is final.
export function parseLive(json) {
    const j = json ?? {}
    return {
        title: j.live?.title || '',
        section: j.live?.section || '',
        liveIndex: typeof j.liveIndex === 'number' ? j.liveIndex : 0,
        previewIndex: typeof j.previewIndex === 'number' ? j.previewIndex : 0,
        slideCount: typeof j.slideCount === 'number' ? j.slideCount : 0,
        service: j.service || '',
        cleared: Array.isArray(j.cleared) ? j.cleared.map(String) : []
    }
}
export function isLayerCleared(state, layer) {
    return Array.isArray(state?.cleared) && state.cleared.includes(layer)
}
