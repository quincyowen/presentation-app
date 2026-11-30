// Stub for the PC worker: replace the function bodies. The API below is final.
export function formatClock(seconds) {
    const n = Number(seconds);
    if (!Number.isFinite(n)) return '0:00';
    const negative = n < 0;
    const total = negative ? Math.ceil(-n) : Math.floor(n);
    const minutes = Math.floor(total / 60);
    const secs = total % 60;
    return (negative ? '-' : '') + minutes + ':' + String(secs).padStart(2, '0');
}
