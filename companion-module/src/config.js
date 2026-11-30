// Stub for the PC worker: replace the function bodies. The API below is final.
export function baseURL(config = {}) {
    let host = String(config.host ?? '').trim();
    host = host.replace(/^https?:\/\//, '');
    host = host.replace(/\/+$/, '');
    if (host === '') {
        host = '127.0.0.1';
    }

    const number = Number(config.port);
    let port = Number.isInteger(number) && number >= 1 && number <= 65535 ? number : 8742;

    return 'http://' + host + ':' + port;
}
