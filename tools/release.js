// Raises the version and writes down what changed. It doesn't commit.
//   npm run release -- minor "What is new" "Something else"
// patch: fixes and tuning. minor: something new. major: a big milestone.
import { readFileSync, writeFileSync } from 'node:fs';
import { VERSION } from '../src/version.js';

const [size, ...changes] = process.argv.slice(2);
const at = ['major', 'minor', 'patch'].indexOf(size);
if (at < 0 || changes.length === 0) {
  console.error('Use: npm run release -- major|minor|patch "What changed" ["More"]');
  process.exit(1);
}

const next = VERSION.split('.').map((n, i) => (i < at ? n : i === at ? Number(n) + 1 : 0)).join('.');
const now = new Date();
const today = [now.getFullYear(), now.getMonth() + 1, now.getDate()].map((n) => String(n).padStart(2, '0')).join('-');

const edit = (name, change) => {
  const file = new URL(`../${name}`, import.meta.url);
  const before = readFileSync(file, 'utf8').replaceAll('\r\n', '\n');
  const after = change(before);
  if (after === before) throw new Error(`Could not change ${name}`);
  writeFileSync(file, after);
};
edit('CHANGELOG.md', (text) => text.replace('\n## ', () => (
  `\n## ${next} (${today})\n\n${changes.map((change) => `- ${change}`).join('\n')}\n\n## `)));
edit('package.json', (text) => text.replace(/"version": "[^"]*"/, `"version": "${next}"`));
edit('src/version.js', (text) => text.replace(/'[\d.]+'/, `'${next}'`));
console.log(next);
