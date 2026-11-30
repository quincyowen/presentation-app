export function hexColorRequest(layer, hex) {
    if (layer !== 'screenColor' && layer !== 'background') {
        return null;
    }

    if (hex === null || hex === undefined) {
        hex = '';
    } else {
        hex = String(hex).trim();
        if (hex.startsWith('#')) {
            hex = hex.slice(1);
        }
    }

    if (!/^[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/.test(hex)) {
        return null;
    }

    hex = hex.toUpperCase();

    return {
        method: 'POST',
        path: `/v1/layers/${layer}/color`,
        body: { hex: `#${hex}` }
    };
}
