// Stub for the PC worker: replace the function bodies. The API below is final.
function slideTitle(live) {
    const j = live ?? {}
    const count = typeof j.slideCount === 'number' ? j.slideCount : 0
    if (count <= 0) return ''
    const index = typeof j.liveIndex === 'number' ? j.liveIndex : 0
    const section = j.live?.section || ''
    const base = (index + 1) + '/' + count
    return section ? base + '\n' + section : base
}
module.exports = { slideTitle }
