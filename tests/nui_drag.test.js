'use strict';

const assert = require('assert');
const fs = require('fs');
const path = require('path');
const guardApi = require('../html/nui_guard.js');

function wait(ms) {
    return new Promise(function (resolve) { setTimeout(resolve, ms); });
}

async function run() {
    assert.ok(guardApi.MOVE_GUARD_MS >= 150 && guardApi.MOVE_GUARD_MS <= 250, 'guard is a short anti-double-submit window');

    const guard = guardApi.createMoveGuard(40);
    assert.strictEqual(guard.tryBegin(), true, 'first move is accepted');
    assert.strictEqual(guard.isPending(), true);
    assert.strictEqual(guard.tryBegin(), false, 'immediate duplicate submit is dropped');
    guard.release();
    assert.strictEqual(guard.isPending(), false);
    assert.strictEqual(guard.tryBegin(), true, 'release after a state update allows the next move');
    await wait(50);
    assert.strictEqual(guard.isPending(), false, 'short timeout clears a stuck pending flag');
    assert.strictEqual(guard.tryBegin(), true, 'a later move is not locked out for 1.6s');

    const queue = guardApi.createUpdateQueue();
    assert.strictEqual(queue.onUpdate({ tick: 1 }, true), 'deferred', 'in-flight drag keeps the incoming snapshot');
    assert.deepStrictEqual(queue.peekDeferred(), { tick: 1 });
    assert.strictEqual(queue.onUpdate({ tick: 2 }, true), 'deferred');
    assert.deepStrictEqual(queue.takeDeferred(), { tick: 2 }, 'latest deferred snapshot wins');
    assert.strictEqual(queue.takeDeferred(), null);
    assert.strictEqual(queue.onUpdate({ tick: 3 }, false), 'applied', 'updates apply immediately when no drag is active');

    const app = fs.readFileSync(path.join(__dirname, '..', 'html', 'app.js'), 'utf8');
    assert.ok(!app.includes('1600'), 'the 1.6s move lockout is gone');
    assert.ok(app.includes('createMoveGuard'), 'NUI uses the short move guard');
    assert.ok(app.includes('createUpdateQueue'), 'NUI defers refreshes until the drag finishes');
    assert.ok(!/msg\.action === 'update'[\s\S]{0,220}clearDrag\(\)/.test(app), 'state updates must not cancel an active drag');

    console.log('[PASS] drag guard allows rapid moves and defers NUI refreshes until drop');
}

run().catch(function (err) {
    console.error('[FAIL] drag guard');
    console.error(err && err.stack ? err.stack : err);
    process.exit(1);
});
