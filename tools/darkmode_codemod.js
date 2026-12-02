// One-time migration: hard-coded light colors -> theme colors.
// Run from the project root:  node tools/darkmode_codemod.js
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..', 'lib');
const skip = new Set(['app_colors.dart', 'app_theme.dart']);

const surface = 'Theme.of(context).colorScheme.surface';

// Order matters.
const rules = [
  // Scaffold backgrounds now come from the theme
  [/\r?\n[ \t]*backgroundColor: AppColors\.background,/g, ''],

  // Text colors: inherit from the theme (the light theme's onSurface is the
  // same dark navy, so light mode looks the same)
  [/\? AppColors\.textDark :/g, '? null :'],
  [/Colors\.white : AppColors\.textDark/g, 'Colors.white : null'],
  [/\?\? AppColors\.textDark/g, '?? Theme.of(context).colorScheme.onSurface'],
  [/foregroundColor: AppColors\.textDark,\s*/g, ''],
  [/\s*color: AppColors\.textDark,/g, ''],
  [/,\s*color: AppColors\.textDark(?=\s*\))/g, ''],
  [/color: AppColors\.textDark(?=\s*\))/g, ''],

  // Card and button surfaces
  [/color: Colors\.white,(\s*borderRadius:)/g, `color: ${surface},$1`],
  [/backgroundColor: Colors\.white,/g, `backgroundColor: ${surface},`],
  [/AppColors\.primary : Colors\.white,/g, `AppColors.primary : ${surface},`],
  [/const Color\(0xFFDAEAF7\)/g, 'Theme.of(context).colorScheme.surfaceContainerHigh'],

  // Anything still using the old light background
  [/AppColors\.background/g, 'Theme.of(context).scaffoldBackgroundColor'],
];

function walk(dir) {
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap((e) => {
    const full = path.join(dir, e.name);
    if (e.isDirectory()) return walk(full);
    return e.name.endsWith('.dart') ? [full] : [];
  });
}

let changed = 0;
for (const file of walk(root)) {
  if (skip.has(path.basename(file))) continue;
  const original = fs.readFileSync(file, 'utf8');
  let text = original;
  for (const [pattern, replacement] of rules) {
    text = text.replace(pattern, replacement);
  }
  if (text !== original) {
    fs.writeFileSync(file, text, 'utf8');
    console.log('updated', path.relative(root, file));
    changed++;
  }
}
console.log(`\n${changed} file(s) updated.`);