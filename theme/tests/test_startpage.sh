#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
HOME="$(mktemp -d)"; export HOME
trap 'rm -rf "$HOME"' EXIT
export ROSEPINE_DRY_RUN=1
theme/bin/rosepine-switch main
cd "$HOME/.local/state/rose-pine"
grep -q 'color-scheme: light' startpage-dawn.css
grep -q 'color-scheme: dark' startpage-main.css
grep -q 'color-scheme: dark' startpage.css
cd "$OLDPWD"
node <<'JS'
const fs = require('fs'), vm = require('vm'), assert = require('assert');
const html = fs.readFileSync('stow/firefox/.config/startpage/index.html', 'utf8');
const script = html.match(/<script>([\s\S]*?)<\/script>/)[1];
for (const [search, file] of [['?theme=dawn','startpage-dawn.css'], ['?theme=main','startpage-main.css'], ['?theme=other','startpage.css'], ['', 'startpage.css']]) {
  const theme = { href: html.match(/id="theme".*?href="([^"]+)"/)[1], getAttribute(k) {return this[k]} };
  const document = {getElementById: id => id === 'theme' ? theme : {}};
  vm.runInNewContext(script, {URLSearchParams, location:{search}, document, setInterval:fn=>fn()});
  assert.equal(theme.href.split('?')[0], '../../.local/state/rose-pine/'+file);
}
JS
