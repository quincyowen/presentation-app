function counterTitle(json) {
    if (json === null || json === undefined) {
        return '--';
    }

    const count = Number(json.slideCount);
    const index = Number(json.liveIndex) || 0;

    if (!Number.isInteger(count) || count <= 0) {
        return '--';
    }

    const clampedIndex = Math.max(0, Math.min(index, count - 1));
    return (clampedIndex + 1) + '/' + count;
}
module.exports = { counterTitle }
