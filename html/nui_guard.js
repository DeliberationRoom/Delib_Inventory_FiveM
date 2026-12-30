(function (root, factory) {
    const api = factory();
    if (typeof module === 'object' && module.exports) {
        module.exports = api;
    }
    root.DelibNuiGuard = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function () {
    const MOVE_GUARD_MS = 200;

    function createMoveGuard(timeoutMs) {
        const wait = timeoutMs == null ? MOVE_GUARD_MS : Number(timeoutMs);
        let pending = false;
        let timer = null;

        function clearTimer() {
            if (timer != null) {
                clearTimeout(timer);
                timer = null;
            }
        }

        return {
            timeoutMs: wait,
            tryBegin: function () {
                if (pending) return false;
                pending = true;
                clearTimer();
                timer = setTimeout(function () {
                    pending = false;
                    timer = null;
                }, wait);
                return true;
            },
            release: function () {
                pending = false;
                clearTimer();
            },
            isPending: function () {
                return pending;
            },
        };
    }

    function createUpdateQueue() {
        let deferred = null;
        return {
            onUpdate: function (data, dragging) {
                if (dragging) {
                    deferred = data;
                    return 'deferred';
                }
                deferred = null;
                return 'applied';
            },
            takeDeferred: function () {
                const data = deferred;
                deferred = null;
                return data;
            },
            peekDeferred: function () {
                return deferred;
            },
            clear: function () {
                deferred = null;
            },
        };
    }

    return {
        MOVE_GUARD_MS: MOVE_GUARD_MS,
        createMoveGuard: createMoveGuard,
        createUpdateQueue: createUpdateQueue,
    };
});
