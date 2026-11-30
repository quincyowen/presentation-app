// Stub for the PC worker: replace the function bodies. The API below is final.
function postInit(body) {
    return {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(body || {})
    };
}
module.exports = { postInit }
