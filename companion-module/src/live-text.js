export function liveText(json, max) {
    max = Number(max);
    if (!Number.isFinite(max) || max < 10) {
        max = 60;
    }

    let lines = [];
    if (Array.isArray(json?.live?.lines)) {
        lines = json.live.lines
            .filter(line => typeof line === 'string')
            .map(line => line.trim())
            .filter(line => line.length > 0);
    }

    let result = lines.join(' / ');
    if (result.length > max) {
        result = result.slice(0, max - 1).trim() + '…';
    }

    return result;
}
