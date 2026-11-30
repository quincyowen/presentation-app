// Stub for the PC worker: replace the function bodies. The API below is final.
function reconnectDelay(failures) {
    // Convert failures to a number and drop the fraction
    const count = Math.max(0, Math.floor(Number(failures) || 0));

    // Delay starts at 500 and doubles for each failure
    let delay = 500 * Math.pow(2, count);

    // Never more than 30000
    return Math.min(delay, 30000);
}
module.exports = { reconnectDelay }
