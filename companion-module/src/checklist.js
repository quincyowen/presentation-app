export function checklistSummary(json) {
    if (!json || !Array.isArray(json.checks)) {
        return { passed: 0, total: 0, failing: [] };
    }

    let passed = 0;
    let total = 0;
    const failing = [];

    for (const check of json.checks) {
        if (typeof check === 'object' && check !== null) {
            total++;
            if (check.ok === true) {
                passed++;
            } else {
                failing.push(String(check.title || ''));
            }
        }
    }

    return { passed, total, failing };
}
