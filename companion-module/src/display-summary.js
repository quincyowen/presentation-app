export function displaySummary(json) {
    if (!json || !Array.isArray(json.displays)) {
        return { count: 0, label: '' };
    }

    const displays = json.displays.filter(d => d && typeof d === 'object');
    const count = displays.length;

    const labels = displays.map(d => {
        const name = d.name && d.name.trim() ? d.name.trim() : 'Display';
        const width = Number.isFinite(Number(d.width)) ? Number(d.width) : 0;
        const height = Number.isFinite(Number(d.height)) ? Number(d.height) : 0;
        return `${name} ${width}x${height}`;
    });

    return { count, label: labels.join(', ') };
}
