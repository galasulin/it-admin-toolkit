// Vite plugin: writes THIRD-PARTY-NOTICES.txt from the licence files of the packages that really end up in the bundle.
// A bundled package without a licence text stops the build.
import { existsSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const read = f => readFileSync(f, 'utf8').replace(/\r\n/g, '\n').trim();
const line = '='.repeat(78);

// GSAP ships no licence file: its package refers to the terms on its site, and its source carries this notice.
const gsapNotice = dir => {
  const m = read(join(dir, 'gsap-core.js')).match(/\/\*!([\s\S]*?)\*\//);
  if (!m) throw new Error('GSAP copyright notice not found');
  return m[1].split('\n').map(l => l.replace(/^\s*\* ?/, '').trim()).join('\n').trim();
};

export default function notices(root, out) {
  const used = new Set();
  let gsap = '';
  return {
    name: 'third-party-notices',
    apply: 'build',
    enforce: 'post',
    generateBundle(_, bundle) {
      for (const c of Object.values(bundle)) {
        if (c.type !== 'chunk') continue;
        for (const [id, m] of Object.entries(c.modules)) {
          const [, path] = id.replace(/\\/g, '/').split(/node_modules\/(?!.*node_modules\/)/);
          if (path && m.renderedLength > 0) used.add(path.split('/').slice(0, path.startsWith('@') ? 2 : 1).join('/'));
        }
      }
      for (const f of ['ibm-plex-mono', 'ibm-plex-sans-hebrew']) used.add(`@fontsource/${f}`);
      const parts = [];
      for (const name of [...used].sort()) {
        const dir = join(root, 'node_modules', name);
        const pkg = JSON.parse(read(join(dir, 'package.json')));
        const file = readdirSync(dir).find(f => /^licen[sc]e/i.test(f));
        let text = file && read(join(dir, file));
        if (name === 'gsap') {
          gsap = gsapNotice(dir);
          text = `${gsap}\n\nThe full terms are published by the owner at the address above. They allow use at no\ncharge as long as end users are not charged to use the product.`;
        }
        if (!text) this.error(`No licence text for ${name}`);
        parts.push(`${line}\n${name} ${pkg.version}\nLicence: ${name === 'gsap' ? "GSAP Standard 'no charge' licence" : pkg.license}\n${line}\n\n${text}`);
      }
      const bits = join(root, 'src/bits/LICENSE.md');
      if (!existsSync(bits)) this.error('src/bits/LICENSE.md is missing');
      parts.push(`${line}\nReact Bits (components in app/ui-src/src/bits, adapted)\nLicence: MIT + Commons Clause\n${line}\n\n${read(bits)}`);
      writeFileSync(out, `THIRD-PARTY NOTICES\n\nThe scripts and the interface of IT Toolkit are under the MIT licence in the LICENSE file.\nThe software below is included in the interface and stays under its own licence, not under\nthat file. This list is generated from the packages in the build.\n\nThe files in app/ui-src/src/bits also stay under their own licence (React Bits, below)\nand not under the MIT licence of this repository.\n\n${parts.join('\n\n')}\n`);
      // The minifier drops the notices from the code, and they have to stay with it.
      for (const c of Object.values(bundle)) if (c.type === 'chunk' && c.isEntry) c.code = `/*!\nThird-party software in this file: see THIRD-PARTY-NOTICES.txt\n\n${gsap}\n*/\n${c.code}`;
    }
  };
}
