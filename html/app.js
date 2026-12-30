(function () {
    const app = document.getElementById('app');
    const playerGrid = document.getElementById('player-grid');
    const otherGrid = document.getElementById('other-grid');
    const otherPanel = document.getElementById('other-panel');
    const tooltip = document.getElementById('tooltip');
    const menu = document.getElementById('menu');
    const ghost = document.getElementById('drag-ghost');
    const hotbarEl = document.getElementById('hotbar');
    const tabsEl = document.getElementById('armory-tabs');
    const armoryActions = document.getElementById('armory-actions');

    const state = {
        open: false,
        data: null,
        drag: null,
        hover: null,
        pending: false,
        lastClick: null,
        moveGuard: (window.DelibNuiGuard && window.DelibNuiGuard.createMoveGuard)
            ? window.DelibNuiGuard.createMoveGuard(window.DelibNuiGuard.MOVE_GUARD_MS)
            : null,
        updateQueue: (window.DelibNuiGuard && window.DelibNuiGuard.createUpdateQueue)
            ? window.DelibNuiGuard.createUpdateQueue()
            : null,
        preview: typeof GetParentResourceName !== 'function',
        openKey: 'I',
    };

    function typingTarget(el) {
        if (!el) return false;
        const tag = String(el.tagName || '').toUpperCase();
        return tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT' || !!el.isContentEditable;
    }

    function rememberOpenKey(data) {
        if (data && data.openKey) {
            state.openKey = String(data.openKey);
        }
    }

    function clearDrag() {
        state.drag = null;
        ghost.classList.add('hidden');
        ghost.innerHTML = '';
    }

    function nui(name, payload) {
        if (state.preview) {
            handlePreview(name, payload || {});
            return;
        }
        const locks = { move: 1, quickMove: 1, standardIssue: 1, split: 1, drop: 1 };
        if (locks[name]) {
            if (state.moveGuard) {
                if (!state.moveGuard.tryBegin()) return;
            } else if (state.pending) {
                return;
            } else {
                state.pending = true;
                setTimeout(function () { state.pending = false; }, 200);
            }
        }
        fetch('https://' + GetParentResourceName() + '/' + name, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify(payload || {}),
        }).catch(function () {
            state.pending = false;
            if (state.moveGuard) state.moveGuard.release();
        });
    }

    function applyQueuedUpdate() {
        if (!state.updateQueue) return;
        const deferred = state.updateQueue.takeDeferred();
        if (deferred) render(deferred);
    }

    function slotAt(slots, index) {
        if (!slots || index == null) return null;
        const n = Number(index);
        if (!n) return null;
        // JSON arrays from Lua 1..n tables are 0-based in JS. Never read slots[n]
        // on an array: that is the neighbouring slot and caused adjacent-item mutation.
        if (Array.isArray(slots)) {
            return slots[n - 1] != null ? slots[n - 1] : null;
        }
        if (slots[String(n)] != null) return slots[String(n)];
        if (slots[n] != null) return slots[n];
        return null;
    }

    function weightState(used, max) {
        if (!max || max <= 0) return 'ok';
        const f = used / max;
        if (f >= 0.95) return 'full';
        if (f >= 0.70) return 'warn';
        return 'ok';
    }

    function setWeight(bar, used, max) {
        const span = bar.querySelector('span');
        const frac = !max || max <= 0 ? 0 : Math.max(0, Math.min(1, used / max));
        span.style.width = (frac * 100).toFixed(1) + '%';
        bar.classList.remove('warn', 'full');
        const st = weightState(used, max);
        if (st !== 'ok') bar.classList.add(st);
    }

    function iconHtml(item) {
        return DelibIcons.resolve(item) || DelibIcons.fallback(item);
    }

    function renderGrid(el, inv, panel) {
        const cols = (inv && inv.columns) || 5;
        const count = (inv && inv.slotCount) || cols * ((inv && inv.rows) || 5);
        el.style.gridTemplateColumns = 'repeat(' + cols + ', 1fr)';
        el.innerHTML = '';
        for (let i = 1; i <= count; i++) {
            const item = slotAt(inv && inv.slots, i);
            const slot = document.createElement('div');
            slot.className = 'slot';
            slot.dataset.panel = panel;
            slot.dataset.slot = String(i);
            if (item) {
                slot.classList.add('filled');
                if (item.category) slot.classList.add('cat-' + String(item.category).toLowerCase());
                slot.innerHTML = iconHtml(item) +
                    '<div class="icon-name">' + item.name + '</div>' +
                    '<div class="catbar"></div>' +
                    (item.count > 1 ? '<div class="count">x' + item.count + '</div>' : '');
                if (item.meta && item.meta.ammo && item.category === 'weapon') {
                    slot.innerHTML += '<div class="badge">' + item.meta.ammo + '</div>';
                }
            }
            el.appendChild(slot);
        }
    }

    function renderHotbar(payload) {
        const visible = payload && payload.visible;
        const slots = (payload && payload.slots) || [];
        const keys = (payload && payload.keys) || ['1', '2', '3', '4', '5'];
        const active = (payload && payload.active) || '';
        const activeSlot = Number((payload && payload.activeSlot) || 0);
        if (payload && payload.accent) {
            document.documentElement.style.setProperty('--accent', payload.accent);
        }
        hotbarEl.classList.toggle('hidden', !visible);
        hotbarEl.innerHTML = '';
        for (let i = 1; i <= 5; i++) {
            const entry = slotAt(slots, i) || {};
            const item = entry.item;
            const slot = document.createElement('div');
            slot.className = 'slot';
            slot.dataset.hotbar = String(i);
            slot.innerHTML = '<div class="key">' + (keys[i - 1] || i) + '</div>';
            if (item) {
                slot.classList.add('filled');
                slot.innerHTML += iconHtml(item) + (entry.count > 1 ? '<div class="count">x' + entry.count + '</div>' : '');
                const nameMatch = active && item.name && item.name.toLowerCase() === String(active).toLowerCase();
                if ((activeSlot && activeSlot === i) || (!activeSlot && nameMatch)) {
                    slot.classList.add('inhand');
                    slot.innerHTML += '<div class="inhand-label">IN HAND</div>';
                }
            }
            hotbarEl.appendChild(slot);
        }
    }

    function render(data) {
        state.data = data;
        if (!data) return;
        if (data.accent) document.documentElement.style.setProperty('--accent', data.accent);
        document.getElementById('player-title').textContent = data.title || 'INVENTORY';
        document.getElementById('player-eyebrow').textContent = data.playerEyebrow || 'Officer';
        const p = data.player || {};
        document.getElementById('player-sub').textContent =
            (p.totalWeight || 0).toFixed(1) + (p.maxWeight ? ' / ' + p.maxWeight + ' kg' : ' kg') +
            '   |   ' + (p.usedSlots || 0) + ' / ' + (p.slotCount || 25) + ' slots';
        setWeight(document.getElementById('player-weight'), p.totalWeight || 0, p.maxWeight || 0);
        renderGrid(playerGrid, p, 'player');

        const hasOther = !!data.other;
        otherPanel.classList.toggle('hidden', !hasOther);
        armoryActions.classList.toggle('hidden', !data.armory);
        tabsEl.classList.toggle('hidden', !data.armory);
        document.getElementById('other-weight-wrap').classList.toggle('hidden', !!data.armory);
        if (hasOther) {
            document.getElementById('other-title').textContent = data.otherTitle || 'TRUNK';
            document.getElementById('other-eyebrow').textContent = data.armory
                ? 'Armory'
                : (data.mode === 'ped' ? 'Search' : (data.storageName === 'glovebox' ? 'Vehicle' : 'Storage'));
            const o = data.other;
            document.getElementById('other-sub').textContent = data.armory
                ? 'Unlimited stock - take what you need'
                : ((o.totalWeight || 0).toFixed(1) + (o.maxWeight ? ' / ' + o.maxWeight + ' kg' : ' kg') +
                    '   |   ' + (o.usedSlots || 0) + ' / ' + (o.slotCount || 0) + ' slots');
            setWeight(document.getElementById('other-weight'), o.totalWeight || 0, o.maxWeight || 0);
            renderGrid(otherGrid, o, data.armory ? 'armory' : (data.mode === 'ped' ? 'ped' : (data.mode === 'glovebox' ? 'glovebox' : 'trunk')));
        }
        if (data.armory) {
            tabsEl.innerHTML = '';
            (data.tabs || []).forEach(function (tab) {
                const btn = document.createElement('button');
                btn.type = 'button';
                btn.textContent = tab;
                if (tab === data.tab) btn.classList.add('active');
                btn.addEventListener('click', function () { nui('armoryTab', { tab: tab }); });
                tabsEl.appendChild(btn);
            });
        }
        renderHotbar({
            visible: true,
            slots: data.hotbar || [],
            keys: ['1', '2', '3', '4', '5'],
            active: data.active || '',
            activeSlot: data.activeSlot || 0,
            accent: data.accent,
        });
        hotbarEl.classList.remove('hidden');
    }

    function hideOverlays() {
        tooltip.classList.add('hidden');
        menu.classList.add('hidden');
    }

    function showTooltip(item, x, y) {
        if (!item) {
            tooltip.classList.add('hidden');
            return;
        }
        const meta = [];
        if (item.caseNumber) meta.push('Case ' + item.caseNumber);
        if (item.evidenceId) meta.push('Evidence ID ' + item.evidenceId);
        if (item.stage) meta.push('Stage ' + item.stage);
        const extra = item.meta || {};
        Object.keys(extra).forEach(function (k) {
            const lk = k.toLowerCase();
            if (['icon', 'description', 'weaponhash', 'issued', 'use', 'consume', 'casenumber', 'evidenceid', 'stage', 'name', 'count', 'category', 'weight', 'source'].indexOf(lk) >= 0) return;
            meta.push(k + ' ' + extra[k]);
        });
        tooltip.innerHTML =
            '<div class="tip-head">' + iconHtml(item) +
            '<div class="tip-copy"><h2>' + item.name + '</h2><div class="meta">' + (item.category || '') +
            ' · ' + (item.unitWeight || 0) + ' kg · x' + item.count + '</div></div></div>' +
            (extra.description ? '<div class="meta">' + extra.description + '</div>' : '') +
            meta.map(function (m) { return '<div class="meta">' + m + '</div>'; }).join('');
        tooltip.classList.remove('hidden');
        const w = tooltip.offsetWidth;
        const h = tooltip.offsetHeight;
        let left = x + 16;
        let top = y + 16;
        if (left + w > window.innerWidth - 8) left = x - w - 12;
        if (top + h > window.innerHeight - 8) top = y - h - 12;
        tooltip.style.left = Math.max(8, left) + 'px';
        tooltip.style.top = Math.max(8, top) + 'px';
    }

    function itemAt(panel, slot) {
        if (!state.data) return null;
        if (panel === 'player') return slotAt(state.data.player && state.data.player.slots, slot);
        return slotAt(state.data.other && state.data.other.slots, slot);
    }

    function openMenu(panel, slot, x, y) {
        const item = itemAt(panel, slot);
        if (!item) return;
        tooltip.classList.add('hidden');
        const storageOpen = !!(state.data && state.data.other);
        const storageName = (state.data && state.data.storageName) || 'trunk';
        const rows = [];
        rows.push({ id: 'use', label: 'Use' });
        rows.push({ id: 'inspect', label: 'Inspect' });
        if (item.count > 1) rows.push({ id: 'split', label: 'Split / Half' });
        if (storageOpen) rows.push({ id: 'transfer', label: panel === 'player' ? ('Transfer to ' + storageName) : 'Transfer to inventory' });
        menu.innerHTML = '';
        rows.forEach(function (row) {
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.textContent = row.label;
            btn.addEventListener('click', function () {
                if (row.id === 'use') nui('use', { panel: panel, slot: slot });
                if (row.id === 'inspect') {
                    nui('inspect', { text: item.name + ' x' + item.count });
                    showTooltip(item, x, y);
                }
                if (row.id === 'split') nui('split', { panel: panel, slot: slot });
                if (row.id === 'transfer') nui('quickMove', { panel: panel, slot: slot });
                menu.classList.add('hidden');
            });
            menu.appendChild(btn);
        });
        if (panel === 'player' && !(state.data && state.data.armory)) {
            const hot = document.createElement('div');
            hot.className = 'hotrow';
            hot.innerHTML = '<span>Hotbar</span>';
            for (let i = 1; i <= 5; i++) {
                const b = document.createElement('button');
                b.type = 'button';
                b.textContent = String(i);
                b.addEventListener('click', function () {
                    nui('assignHotbar', { hotbarSlot: i, panel: 'player', slot: slot });
                    menu.classList.add('hidden');
                });
                hot.appendChild(b);
            }
            menu.appendChild(hot);
        }
        const drop = document.createElement('button');
        drop.type = 'button';
        drop.className = 'danger';
        drop.textContent = 'Drop';
        drop.addEventListener('click', function () {
            nui('drop', { panel: panel, slot: slot, count: item.count });
            menu.classList.add('hidden');
        });
        menu.appendChild(drop);
        menu.classList.remove('hidden');
        menu.style.left = Math.min(x, window.innerWidth - 240) + 'px';
        menu.style.top = Math.min(y, window.innerHeight - 260) + 'px';
    }

    function targetFromPoint(x, y) {
        const el = document.elementFromPoint(x, y);
        if (!el) return null;
        const slot = el.closest('.slot');
        if (!slot) return { outside: true };
        if (slot.dataset.hotbar) return { hotbar: Number(slot.dataset.hotbar) };
        return { panel: slot.dataset.panel, slot: Number(slot.dataset.slot) };
    }

    document.getElementById('close-btn').addEventListener('click', function () { nui('close'); });
    document.getElementById('std-btn').addEventListener('click', function () { nui('standardIssue'); });
    document.getElementById('ret-btn').addEventListener('click', function () { nui('returnGear'); });

    document.addEventListener('mousemove', function (e) {
        if (state.drag) {
            ghost.style.left = (e.clientX - 32) + 'px';
            ghost.style.top = (e.clientY - 32) + 'px';
        }
        if (!state.open || state.drag || !menu.classList.contains('hidden')) {
            tooltip.classList.add('hidden');
            return;
        }
        const t = targetFromPoint(e.clientX, e.clientY);
        document.querySelectorAll('.slot.hover').forEach(function (n) { n.classList.remove('hover'); });
        if (t && t.panel) {
            const item = itemAt(t.panel, t.slot);
            showTooltip(item, e.clientX, e.clientY);
        } else {
            tooltip.classList.add('hidden');
        }
    });

    document.addEventListener('mousedown', function (e) {
        if (!state.open) return;
        if (e.button === 0 && !e.target.closest('#menu')) menu.classList.add('hidden');
        const t = targetFromPoint(e.clientX, e.clientY);
        if (e.button === 2) {
            e.preventDefault();
            if (t && t.hotbar) {
                nui('clearHotbar', { slot: t.hotbar });
                return;
            }
            if (t && t.panel && itemAt(t.panel, t.slot)) {
                openMenu(t.panel, t.slot, e.clientX, e.clientY);
                return;
            }
            if (!e.target.closest('.panel') && !e.target.closest('#menu') && !e.target.closest('.hotbar')) {
                nui('close');
            }
            return;
        }
        if (e.button !== 0 || !t) return;
        if (t.hotbar) {
            const entry = (state.data.hotbar || [])[t.hotbar] || (state.data.hotbar || [])[t.hotbar - 1];
            if (entry && entry.item) {
                state.drag = { hotbar: t.hotbar, item: entry.item };
                ghost.innerHTML = iconHtml(entry.item);
                ghost.classList.remove('hidden');
            }
            return;
        }
        if (!t.panel) return;
        const item = itemAt(t.panel, t.slot);
        if (!item) return;
        const now = Date.now();
        const dbl = state.lastClick && state.lastClick.panel === t.panel && state.lastClick.slot === t.slot && (now - state.lastClick.at) < 320;
        state.lastClick = { panel: t.panel, slot: t.slot, at: now };
        if ((e.shiftKey || dbl) && state.data.other) {
            nui('quickMove', { panel: t.panel, slot: t.slot });
            return;
        }
        const count = e.ctrlKey && item.count > 1 ? Math.ceil(item.count / 2) : item.count;
        state.drag = { panel: t.panel, slot: t.slot, count: count, item: item };
        ghost.innerHTML = iconHtml(item);
        ghost.classList.remove('hidden');
        tooltip.classList.add('hidden');
    });

    document.addEventListener('mouseup', function (e) {
        if (!state.drag) return;
        const drag = state.drag;
        clearDrag();
        const t = targetFromPoint(e.clientX, e.clientY);
        let mutated = false;
        if (drag.hotbar) {
            if (t && t.hotbar && t.hotbar !== drag.hotbar) {
                nui('swapHotbar', { from: drag.hotbar, to: t.hotbar });
                mutated = true;
            } else if (!t || t.outside || !t.hotbar) {
                nui('clearHotbar', { slot: drag.hotbar });
                mutated = true;
            }
        } else if (t && t.hotbar && drag.panel === 'player') {
            nui('assignHotbar', { hotbarSlot: t.hotbar, panel: 'player', slot: drag.slot });
            mutated = true;
        } else if (t && t.panel) {
            nui('move', {
                fromPanel: drag.panel,
                fromSlot: drag.slot,
                toPanel: t.panel,
                toSlot: t.slot,
                count: drag.count,
            });
            mutated = true;
        }
        if (mutated) {
            if (state.updateQueue) state.updateQueue.clear();
        } else {
            applyQueuedUpdate();
        }
    });

    document.addEventListener('contextmenu', function (e) { e.preventDefault(); });
    document.addEventListener('keydown', function (e) {
        if (!state.open) return;
        if (e.key === 'Escape' || e.key === 'Backspace') {
            if (!menu.classList.contains('hidden')) {
                menu.classList.add('hidden');
                return;
            }
            nui('close');
            return;
        }
        if (e.ctrlKey || e.metaKey || e.altKey) return;
        if (typingTarget(e.target) || typingTarget(document.activeElement)) return;
        const pressed = String(e.key || '');
        const want = String(state.openKey || 'I');
        if (pressed.toLowerCase() === want.toLowerCase()) {
            e.preventDefault();
            nui('close');
        }
    });

    window.addEventListener('message', function (event) {
        const msg = event.data || {};
        if (msg.action === 'open') {
            state.open = true;
            rememberOpenKey(msg.data);
            app.classList.remove('hidden');
            requestAnimationFrame(function () { app.classList.add('visible'); });
            render(msg.data);
        } else if (msg.action === 'update') {
            state.pending = false;
            if (state.moveGuard) state.moveGuard.release();
            rememberOpenKey(msg.data);
            if (state.updateQueue) {
                const result = state.updateQueue.onUpdate(msg.data, !!state.drag);
                if (result === 'deferred') return;
            }
            render(msg.data);
        } else if (msg.action === 'close') {
            state.open = false;
            state.pending = false;
            if (state.moveGuard) state.moveGuard.release();
            if (state.updateQueue) state.updateQueue.clear();
            clearDrag();
            app.classList.remove('visible');
            hideOverlays();
            setTimeout(function () { if (!state.open) app.classList.add('hidden'); }, 150);
        } else if (msg.action === 'hotbar') {
            if (!state.open) renderHotbar(msg.data || {});
        }
    });

    function sampleItem(name, count, category, weight, meta) {
        const icons = {
            'Combat Pistol': 'duty_pistol', 'Stun Gun': 'taser', 'Nightstick': 'nightstick',
            'Carbine Rifle': 'carbine_rifle', 'Pump Shotgun': 'pump_shotgun', Flashlight: 'flashlight',
            'Tactical Light': 'tactical_light', 'Slim Jim': 'slim_jim', 'Fingerprint Kit': 'fingerprint_kit',
            'Evidence Bags': 'evidence_bags', Handcuffs: 'handcuffs', Camera: 'camera', Medkit: 'first_aid_kit',
            'Body Armor': 'body_armor', 'Pistol Ammo Box': 'pistol_ammo_box', Radio: 'police_radio',
            Casing: 'loaded_magazine',
        };
        meta = meta || {};
        if (!meta.icon && icons[name]) meta.icon = icons[name];
        return { name: name, count: count, category: category, unitWeight: weight, meta: meta, caseNumber: meta && meta.caseNumber, evidenceId: meta && meta.evidenceId, stage: meta && meta.stage };
    }

    function previewArmoryTab(tab) {
        const catalogs = {
            Weapons: {
                1: sampleItem('Combat Pistol', 1, 'weapon', 1.0, { ammo: '48' }),
                2: sampleItem('Stun Gun', 1, 'weapon', 0.4, { ammo: '1' }),
                3: sampleItem('Nightstick', 1, 'weapon', 0.5, {}),
                4: sampleItem('Carbine Rifle', 1, 'weapon', 3.0, { ammo: '90' }),
                5: sampleItem('Pump Shotgun', 1, 'weapon', 3.0, { ammo: '24' }),
            },
            Lights: {
                1: sampleItem('Flashlight', 1, 'weapon', 0.3, {}),
                2: sampleItem('Tactical Light', 1, 'tool', 0.2, { use: 'tactlight' }),
            },
            Tools: {
                1: sampleItem('Slim Jim', 1, 'tool', 0.3, {}),
                2: sampleItem('Fingerprint Kit', 1, 'tool', 1.0, {}),
                3: sampleItem('Evidence Bags', 5, 'tool', 0.1, {}),
                4: sampleItem('Handcuffs', 2, 'tool', 0.3, {}),
                5: sampleItem('Camera', 1, 'tool', 0.8, {}),
            },
            Medical: {
                1: sampleItem('Medkit', 1, 'medical', 1.0, { use: 'heal' }),
            },
            'Armor/Ammo': {
                1: sampleItem('Body Armor', 1, 'tool', 3.0, { use: 'armor' }),
                2: sampleItem('Pistol Ammo Box', 1, 'ammo', 0.5, { ammoQty: '48' }),
            },
        };
        const slots = catalogs[tab] || catalogs.Weapons;
        return { columns: 5, rows: 4, slotCount: 20, maxWeight: 0, usedSlots: Object.keys(slots).length, totalWeight: 0, slots: slots };
    }

    function previewData(mode) {
        const playerSlots = {
            1: sampleItem('Combat Pistol', 1, 'weapon', 1.0, { weaponHash: '1593441988', ammo: '48', use: 'weapon', issued: 'armory' }),
            2: sampleItem('Handcuffs', 2, 'tool', 0.3, { issued: 'armory' }),
            3: sampleItem('Evidence Bags', 5, 'tool', 0.1, { issued: 'armory' }),
            4: sampleItem('Medkit', 1, 'medical', 1.0, { use: 'heal', consume: '1', heal: '100' }),
            6: sampleItem('Fingerprint Kit', 1, 'tool', 1.0, {}),
            8: sampleItem('Casing', 1, 'evidence', 0.2, { evidenceId: 'EV-104', caseNumber: 'C-19', stage: 'collected', description: 'Spent 9mm casing.' }),
        };
        const data = {
            mode: mode || 'trunk',
            storageName: mode === 'glovebox' ? 'glovebox' : (mode === 'armory' ? 'armory' : (mode === 'ped' ? 'pockets' : 'trunk')),
            title: mode === 'ped' ? 'OFFICER INVENTORY' : 'INVENTORY',
            playerEyebrow: 'Officer',
            armory: mode === 'armory',
            accent: '#3AB0E0',
            openKey: 'I',
            activeSlot: 3,
            player: { columns: 5, rows: 5, slotCount: 25, maxWeight: 30, usedSlots: 6, totalWeight: 4.7, slots: playerSlots },
            hotbar: [
                null,
                { item: playerSlots[1], count: 1 },
                { item: playerSlots[2], count: 2 },
                { item: playerSlots[6], count: 1 },
                null,
                null,
            ],
            active: 'Fingerprint Kit',
            tabs: ['Weapons', 'Lights', 'Tools', 'Medical', 'Armor/Ammo'],
            tab: 'Weapons',
        };
        data.hotbar = {
            1: { item: playerSlots[1], count: 1 },
            2: { item: playerSlots[2], count: 2 },
            3: { item: playerSlots[6], count: 1 },
        };
        if (mode === 'player') return data;
        if (mode === 'glovebox') {
            data.otherTitle = 'GLOVEBOX  -  12ABC345';
            data.other = { columns: 3, rows: 2, slotCount: 6, maxWeight: 8, usedSlots: 1, totalWeight: 0.3, slots: { 1: sampleItem('Radio', 1, 'phone', 0.3, {}) } };
            return data;
        }
        if (mode === 'armory') {
            data.otherTitle = 'ARMORY';
            data.other = previewArmoryTab('Weapons');
            return data;
        }
        if (mode === 'ped') {
            data.otherTitle = 'SUSPECT SEARCH / POCKETS';
            data.other = {
                columns: 4, rows: 3, slotCount: 12, maxWeight: 8, usedSlots: 4, totalWeight: 0.4,
                slots: {
                    1: sampleItem("Wallet with Driver's License", 1, 'id', 0.08, { icon: 'wallet_drivers_license' }),
                    2: sampleItem('Smartphone', 1, 'phone', 0.18, { icon: 'smartphone_notification' }),
                    3: sampleItem('House Keys', 1, 'misc', 0.06, { icon: 'house_keys' }),
                    4: sampleItem('Cocaine Baggie', 1, 'drug', 0.04, { icon: 'cocaine_baggie' }),
                },
            };
            return data;
        }
        data.otherTitle = 'TRUNK  -  POLICE  12ABC345';
        data.other = {
            columns: 5, rows: 4, slotCount: 20, maxWeight: 60, usedSlots: 3, totalWeight: 8.2,
            slots: {
                1: sampleItem('Pump Shotgun', 1, 'weapon', 3.0, { ammo: '24' }),
                2: sampleItem('Carbine Rifle', 1, 'weapon', 3.0, { ammo: '90' }),
                3: sampleItem('Body Armor', 1, 'tool', 3.0, { use: 'armor' }),
            },
        };
        return data;
    }

    function recountPreview(inv) {
        if (!inv) return;
        const slots = inv.slots || {};
        let used = 0;
        let weight = 0;
        Object.keys(slots).forEach(function (key) {
            const item = slots[key];
            if (!item) return;
            used += 1;
            weight += (Number(item.unitWeight) || 0) * (Number(item.count) || 0);
        });
        inv.usedSlots = used;
        inv.totalWeight = weight;
    }

    function handlePreview(name, payload) {
        if (name === 'close') {
            state.open = false;
            app.classList.remove('visible');
            app.classList.add('hidden');
            return;
        }
        if (name === 'armoryTab' && state.data) {
            state.data.tab = payload.tab;
            state.data.other = previewArmoryTab(payload.tab);
            render(state.data);
        }
        if (name === 'standardIssue' && state.data) {
            state.data.player.slots[10] = sampleItem('Flashlight', 1, 'weapon', 0.3, { issued: 'armory' });
            render(state.data);
        }
        if ((name === 'move' || name === 'quickMove') && state.data) {
            const fromPanel = payload.fromPanel || payload.panel;
            const fromSlot = payload.fromSlot || payload.slot;
            const toPanel = payload.toPanel || (fromPanel === 'player' ? (state.data.armory ? 'armory' : (state.data.mode === 'ped' ? 'ped' : 'trunk')) : 'player');
            const srcSlots = fromPanel === 'player' ? state.data.player.slots : state.data.other.slots;
            const dstSlots = toPanel === 'player' ? state.data.player.slots : state.data.other.slots;
            const item = slotAt(srcSlots, fromSlot);
            if (item) {
                let dest = payload.toSlot;
                if (!dest) {
                    dest = 1;
                    while (slotAt(dstSlots, dest) && dest < 25) dest += 1;
                }
                if (fromPanel === 'armory') {
                    dstSlots[String(dest)] = sampleItem(item.name, item.count, item.category, item.unitWeight, item.meta);
                } else {
                    dstSlots[String(dest)] = item;
                    delete srcSlots[fromSlot];
                    delete srcSlots[String(fromSlot)];
                }
                recountPreview(state.data.player);
                recountPreview(state.data.other);
                tooltip.classList.add('hidden');
                render(state.data);
            }
        }
    }

    if (state.preview) {
        const params = new URLSearchParams(window.location.search);
        const mode = params.get('mode') || 'trunk';
        state.open = true;
        app.classList.remove('hidden');
        app.classList.add('visible');
        document.body.style.background = '#0b1220';
        const preview = previewData(mode);
        recountPreview(preview.player);
        recountPreview(preview.other);
        render(preview);
        window.DelibPreview = { render: render, previewData: previewData, openMenu: openMenu, showTooltip: showTooltip };
    }
})();
