import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';

import {
  abs,
  exists,
  formatNumber,
  projectMarkdownFiles,
  readJson,
  readText,
  stripFencedCode,
  stripInlineCode,
} from './helpers.mjs';

const contract = readJson('config/repo-contract.json');
const { project, editor, localOnly } = contract;
const docs = projectMarkdownFiles();

test('governance, agent and CI entry files exist', () => {
  const required = [
    'docs/WRITING_STYLE_GUIDE.md',
    'docs/PR_GUIDELINES.md',
    'docs/REVIEW_GUIDELINES.md',
    'docs/MERGE_CRITERIA.md',
    'docs/BUILD_AND_VERIFY.md',
    'docs/NARRALEAF_PROJECT.md',
    'agent/README.md',
    'agent/narraleaf-skills/narraleaf-make-game/SKILL.md',
    'config/repo-contract.json',
    'tests/repo-integrity.test.mjs',
    'tests/docs.test.mjs',
    'tests/agent-resources.test.mjs',
    '.github/pull_request_template.md',
    '.github/CODEOWNERS',
    '.github/workflows/ci.yml',
    'package.json',
    'scripts/refresh-upstream-manifest.mjs',
  ];
  for (const file of required) assert.ok(exists(file), `missing required file: ${file}`);
  assert.ok(docs.includes('README.md'));
  assert.ok(docs.includes('docs/WRITING_STYLE_GUIDE.md'));
});

test('project Markdown files use LF, end with one newline and have no trailing whitespace', () => {
  const failures = [];
  for (const file of docs) {
    const text = readText(file);
    if (text.includes('\r')) failures.push(`${file}: contains CR/CRLF`);
    if (!text.endsWith('\n')) failures.push(`${file}: missing final newline`);
    if (text.endsWith('\n\n')) failures.push(`${file}: more than one trailing newline`);
    for (const [index, line] of text.split('\n').entries()) {
      if (/[ \t]+$/.test(line)) failures.push(`${file}:${index + 1}: trailing whitespace`);
    }
  }
  assert.deepEqual(failures, []);
});

test('each project Markdown file has exactly one top-level heading outside code fences', () => {
  const failures = [];
  for (const file of docs) {
    const body = stripFencedCode(readText(file));
    const headings = body.split('\n').filter((line) => /^# \S/.test(line));
    if (headings.length !== 1) failures.push(`${file}: expected one H1, found ${headings.length}`);
    const firstNonBlank = body.split('\n').find((line) => line.trim() !== '');
    if (!firstNonBlank?.startsWith('# ')) failures.push(`${file}: first non-blank line is not H1`);
  }
  assert.deepEqual(failures, []);
});

test('all relative Markdown links and images in project documents resolve', () => {
  const broken = [];
  let checked = 0;
  for (const file of docs) {
    const body = stripInlineCode(stripFencedCode(readText(file)));
    for (const match of body.matchAll(/!?\[[^\]]*\]\(([^)]+)\)/g)) {
      let destination = match[1].trim();
      if (destination.startsWith('<')) {
        destination = destination.slice(1, destination.indexOf('>'));
      } else {
        destination = destination.split(/\s+/)[0];
      }
      if (!destination) continue;
      if (/^(?:[a-z][a-z0-9+.-]*:|\/\/|#)/i.test(destination)) continue;
      const targetPath = destination.split('#')[0].split('?')[0];
      if (!targetPath) continue;
      let decoded;
      try {
        decoded = decodeURIComponent(targetPath);
      } catch {
        broken.push(`${file}: invalid URL encoding in ${destination}`);
        continue;
      }
      checked += 1;
      const resolved = path.resolve(path.dirname(abs(file)), ...decoded.split('/'));
      if (!fs.existsSync(resolved)) broken.push(`${file}: missing target ${destination}`);
    }
  }
  assert.ok(checked >= 20, `expected to check project links, checked only ${checked}`);
  assert.deepEqual(broken, []);
});

test('README, STATUS and the engine guide state the contract versions', () => {
  const versions = [project.engineVersion, project.runtimeVersion, project.version];
  for (const file of ['README.md', 'STATUS.md', 'docs/NARRALEAF_PROJECT.md']) {
    const text = readText(file);
    for (const version of versions) {
      assert.ok(text.includes(version), `${file} must record version ${version} from config/repo-contract.json`);
    }
  }
});

test('README and STATUS cite the key project counts from the contract', () => {
  const n = formatNumber;
  const readme = readText('README.md');
  for (const needle of [n(editor.story.blocks), n(localOnly.assets.total), `${editor.ui.surfaces} 个界面`, `${editor.story.blockKinds.nodeAction} 个剧情动作节点`]) {
    assert.ok(readme.includes(needle), `README.md must include contract count "${needle}"`);
  }

  const status = readText('STATUS.md');
  for (const needle of [n(editor.story.blocks), n(editor.ui.blueprints), n(localOnly.assets.total), n(localOnly.characterResourceFiles), 'npm test']) {
    assert.ok(status.includes(needle), `STATUS.md must include contract count/evidence "${needle}"`);
  }

  const projectGuide = readText('docs/NARRALEAF_PROJECT.md');
  for (const needle of [n(editor.story.blocks), n(editor.story.blockKinds.action), n(editor.story.blockKinds.control), n(editor.story.blockKinds.nodeAction), n(editor.ui.blueprints), n(localOnly.assets.images), n(localOnly.assets.total)]) {
    assert.ok(projectGuide.includes(needle), `docs/NARRALEAF_PROJECT.md must include contract count "${needle}"`);
  }
});

test('README and CONTRIBUTING link the governance, agent and CI guides', () => {
  for (const file of ['README.md', 'CONTRIBUTING.md']) {
    const text = readText(file);
    for (const guide of [
      'docs/WRITING_STYLE_GUIDE.md',
      'docs/PR_GUIDELINES.md',
      'docs/REVIEW_GUIDELINES.md',
      'docs/MERGE_CRITERIA.md',
      'docs/BUILD_AND_VERIFY.md',
      'agent/README.md',
    ]) {
      assert.ok(text.includes(guide), `${file} must link ${guide}`);
    }
  }
});
