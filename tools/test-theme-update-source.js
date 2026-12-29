#!/usr/bin/env node
/* Регрессионный тест: блок «О теме» ищет обновления и релизы в своём
 * репозитории и через встроенный nightfall-update, а не через апстрим. */
const fs = require('fs');
const assert = require('assert');

const js = fs.readFileSync('luci-theme-nightfall/htdocs/luci-static/nightfall/nightfall.js', 'utf8');
const bot = fs.readFileSync('luci-app-nightfall-monitor/root/usr/libexec/nightfall-bot', 'utf8');

assert.ok(js.includes("var REPO = 'ewgen198409/nightfall-openwrt-24.10'"), 'REPO темы указывает не на этот репозиторий');
assert.ok(!js.includes('Nikolai752/nightfall-openwrt'), 'в теме осталась ссылка на апстрим-репозиторий');
assert.ok(js.includes("updExec('check')"), 'проверка обновлений не использует nightfall-update check');
assert.ok(js.includes('c.new === 1'), 'кэш обновлений не учитывает флаг new');
assert.ok(js.includes("'https://github.com/' + REPO + '/releases'"), '«Страница релизов» не ведёт на релизы этого репозитория');
assert.ok(bot.includes('https://github.com/ewgen198409/nightfall-openwrt-24.10'), 'ссылки бота ведут не на этот репозиторий');
assert.ok(!bot.includes('Nikolai752/nightfall-openwrt'), 'в боте осталась ссылка на апстрим-репозиторий');

console.log('Источник обновлений и ссылки темы/бота проверены.');
