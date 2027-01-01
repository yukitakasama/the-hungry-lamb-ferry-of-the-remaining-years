import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';

import {
  abs,
  candidateFiles,
  exists,
  git,
  readJson,
  readText,
  root,
  sha256,
  trackedFiles,
  walkFiles,
} from './helpers.mjs';

const contract = readJson('config/repo-contract.json');
const expected = contract.editor;

test('repository contract and package metadata are internally consistent', () => {
  assert.equal(contract.schemaVersion, 1);
  assert.equal(contract.project.engine, 'NarraLeaf Studio');
  const pkg = readJson('package.json');
  assert.equal(pkg.private, true);
  assert.equal(pkg.type, 'module');
  assert.equal(pkg.version, contract.project.version);
  assert.match(pkg.scripts.test, /^node --test /);
});

test('audio tracks, save schema and variables match the contract', () => {
  const audio = readJson('editor/audio-tracks.json');
  assert.deepEqual(audio.tracks.map((track) => track.id), expected.audioTracks);

  const saveSchema = readJson('editor/save-schema.json');
  assert.equal(Object.keys(saveSchema.fields).length, expected.saveFields);

  const variables = Object.values(readJson('editor/variables.json').entries);
  assert.equal(variables.length, expected.variables.total);
  const byScope = {};
  for (const variable of variables) {
    byScope[variable.scope] = (byScope[variable.scope] ?? 0) + 1;
  }
  assert.deepEqual(byScope, expected.variables.byScope);
});

test('characters, groups and pose counts match the contract', () => {
  const characterData = readJson('editor/services/character.json');
  const characters = characterData.characters.map((entry) => entry.profile);
  assert.equal(characters.length, expected.characters.total);
  assert.equal(Object.keys(characterData.groups).length, expected.characters.groups);

  const withPoses = characters.filter((character) => (character.appearance?.poses?.length ?? 0) > 0);
  assert.equal(withPoses.length, expected.characters.withPoses);
  const poseCounts = {};
  for (const character of withPoses) poseCounts[character.name] = character.appearance.poses.length;
  assert.deepEqual(poseCounts, expected.characters.poses);
});

test('UI surfaces, elements and blueprint objects match the contract', () => {
  const ui = readJson('editor/ui/uidoc.json');
  assert.equal(ui.surfaces.length, expected.ui.surfaces);
  assert.equal(ui.components.length, expected.ui.components);
  assert.equal(Object.keys(ui.elements).length, expected.ui.elements);

  const graphs = readJson('editor/ui/uigraphs.json');
  const blueprints = graphs.blueprintDocument?.blueprints ?? graphs.blueprints;
  assert.ok(blueprints && typeof blueprints === 'object');
  assert.equal(Object.keys(blueprints).length, expected.ui.blueprints);
});

test('public story index and animation index match the contract', () => {
  const index = readJson('editor/story/index.json');
  assert.equal(index.stories.length, expected.story.chapters);
  assert.ok(index.defaultStoryId);
  assert.equal(index.stories.filter((story) => story.id === index.defaultStoryId).length, 1);

  const animations = readJson('editor/story/animations/index.json');
  assert.equal(animations.animations.length, expected.story.animations);
});

const storyDocumentPath = readJson('editor/story/index.json').stories[0]?.documentPath;
test(
  'private full story document matches the contract when the complete workspace is present',
  { skip: !storyDocumentPath || !exists(storyDocumentPath) ? 'private story document is not present in a public clone' : false },
  () => {
    const document = readJson(storyDocumentPath);
    assert.equal(document.chapters.length, expected.story.chapters);
    const scenes = Object.values(document.scenes);
    assert.equal(scenes.length, expected.story.scenes);
    assert.ok(document.scenes[document.entrySceneId], 'entry scene must exist');
    assert.equal(document.scenes[document.entrySceneId].name, expected.story.entrySceneName);

    const blocks = scenes.flatMap((scene) => Object.values(scene.blocks));
    assert.equal(blocks.length, expected.story.blocks);
    const kinds = {};
    for (const block of blocks) kinds[block.kind] = (kinds[block.kind] ?? 0) + 1;
    assert.deepEqual(kinds, expected.story.blockKinds);
  },
);

test(
  'private asset registries, character resources and translations match the contract when present',
  { skip: !exists('assets/assets.metadata.image.json') ? 'private assets are not present in a public clone' : false },
  () => {
    const metadata = {
      images: readJson('assets/assets.metadata.image.json'),
      fonts: readJson('assets/assets.metadata.font.json'),
      audio: readJson('assets/assets.metadata.audio.json'),
      videos: readJson('assets/assets.metadata.video.json'),
    };
    const counts = Object.fromEntries(Object.entries(metadata).map(([kind, entries]) => [kind, Object.keys(entries).length]));
    assert.deepEqual(counts, {
      images: contract.localOnly.assets.images,
      fonts: contract.localOnly.assets.fonts,
      audio: contract.localOnly.assets.audio,
      videos: contract.localOnly.assets.videos,
    });
    assert.equal(Object.values(counts).reduce((sum, count) => sum + count, 0), contract.localOnly.assets.total);

    if (exists('resources/characters')) {
      assert.equal(walkFiles(abs('resources/characters')).length, contract.localOnly.characterResourceFiles);
    }

    if (exists('editor/localization/zh-Hant.json')) {
      const localization = readJson('editor/localization/zh-Hant.json');
      const units = Object.values(localization.units);
      const statuses = {};
      for (const unit of units) statuses[unit.status] = (statuses[unit.status] ?? 0) + 1;
      assert.equal(units.length, contract.localOnly.locales['zh-Hant'].units);
      assert.deepEqual(statuses, contract.localOnly.locales['zh-Hant'].statuses);
    }
  },
);

const packCandidates = ['.nlstudio/build/staging-web/app/pack.json', '.nlstudio/build/staging/app/pack.json'];
const packPath = packCandidates.find((candidate) => exists(candidate));
test(
  'private production pack records match the pinned engine and runtime versions when present',
  { skip: packPath ? false : 'private Studio staging output is not present in a public clone' },
  () => {
    const pack = readJson(packPath);
    assert.equal(pack.schemaVersion, contract.project.packSchemaVersion);
    assert.equal(pack.engineVersion, contract.project.engineVersion);
    assert.equal(pack.runtimeVersion, contract.project.runtimeVersion);
    assert.equal(pack.project.name, contract.project.name);
    assert.equal(pack.project.identifier, contract.project.identifier);
    assert.equal(pack.project.version, contract.project.version);
    assert.deepEqual(pack.project.metadata.resolution, contract.project.resolution);
  },
);

test(
  'local build checksums match when dist/SHA256SUMS is present',
  { skip: !exists('dist/SHA256SUMS') ? 'private build outputs are not present in a public clone' : false },
  () => {
    const lines = readText('dist/SHA256SUMS').trim().split(/\r?\n/).filter(Boolean);
    assert.ok(lines.length > 0, 'checksum file must not be empty');
    for (const line of lines) {
      const match = line.match(/^([0-9a-f]{64})\s+\*?(.+)$/);
      assert.ok(match, `malformed checksum line: ${line}`);
      const [, expectedHash, filename] = match;
      const artifact = path.join(abs('dist'), filename);
      assert.ok(fs.existsSync(artifact), `missing artifact: ${filename}`);
      assert.equal(sha256(fs.readFileSync(artifact)), expectedHash, `checksum mismatch: ${filename}`);
    }
  },
);

const PRIVATE_PATH = /^(?:assets\/|resources\/characters\/|editor\/story\/stories\/|editor\/localization\/|\.nlstudio\/|\.lore\/|dist\/)/;
const LOCAL_CLIENT_CONFIG = /(?:^|\/)\.mcp\.json$|^opencode\.json$|^\.cursor\/mcp\.json$|^\.gemini\/settings\.json$|\.local\.(?:json|toml|sh)$|(?:^|\/)\.env(?:\.|$)/;

test('tracked and untracked non-ignored files stay inside the public boundary', () => {
  const tracked = trackedFiles();
  assert.ok(tracked.length > 0);
  assert.deepEqual(tracked.filter((file) => PRIVATE_PATH.test(file)), []);
  assert.deepEqual(tracked.filter((file) => LOCAL_CLIENT_CONFIG.test(file)), []);

  const accidental = candidateFiles().filter((file) => PRIVATE_PATH.test(file));
  assert.deepEqual(accidental, [], 'private paths must remain ignored, not merely absent from the index');
});

test('tracked files are limited to the reviewed allowlist', () => {
  const allowedRootFiles = new Set([
    '.gitattributes',
    '.gitignore',
    '.loreignore',
    'AGENTS.md',
    'CONTRIBUTING.md',
    'LICENSE',
    'README.md',
    'STATUS.md',
    'THIRD_PARTY.md',
    'package.json',
    '饿殍：余生渡.nlproj',
  ]);
  const allowedTopLevel = new Set(['.github', 'agent', 'config', 'docs', 'editor', 'scripts', 'tests']);
  const unexpected = trackedFiles().filter((file) => {
    if (allowedRootFiles.has(file)) return false;
    return !allowedTopLevel.has(file.split('/')[0]);
  });
  assert.deepEqual(unexpected, []);
});

test('local private data and ignored client config patterns are covered by .gitignore', () => {
  const samples = [
    'assets/content/example.png',
    'resources/characters/example.png',
    'editor/story/stories/example/storydoc.json',
    'editor/localization/zh-Hant.json',
    '.nlstudio/session.last',
    '.lore/config.toml',
    'dist/example.apk',
    'node_modules/example/index.js',
    '.mcp.json',
    'opencode.json',
    '.cursor/mcp.json',
    '.gemini/settings.json',
    'agent/example.local.json',
    'claude-code.local.toml',
    'local-setup.local.sh',
    '.env',
    'release.keystore',
  ];
  const notIgnored = samples.filter((sample) => {
    const result = git(['check-ignore', '--no-index', '-q', '--', sample], { allowFailure: true });
    return result.status !== 0;
  });
  assert.deepEqual(notIgnored, []);
});

const SECRET_PATTERNS = [
  { name: 'GitHub classic token', pattern: /\bgh[pousr]_[A-Za-z0-9]{36,}\b/ },
  { name: 'GitHub fine-grained token', pattern: /\bgithub_pat_[A-Za-z0-9_]{30,}\b/ },
  { name: 'OpenAI-style key', pattern: /\bsk-[A-Za-z0-9_-]{24,}\b/ },
  { name: 'literal bearer credential', pattern: /\bBearer\s+(?!<TOKEN>|\$\{?[A-Z_]+\}?)[A-Za-z0-9._~+/=-]{20,}/ },
  { name: 'assigned token literal', pattern: /"token"\s*:\s*"(?!<)[A-Za-z0-9._~+/=-]{20,}"/ },
  { name: 'private key block', pattern: /-----BEGIN [A-Z ]*PRIVATE KEY-----/ },
];
const PERSONAL_PATH_PATTERNS = [
  { name: 'Windows user/project absolute path', pattern: /\b[A-Za-z]:[\\/]+(?:Users|Project)[\\/]/i },
  { name: 'Unix personal home path', pattern: /(?:^|[\s`("'])\/(?:home|Users)\/[A-Za-z0-9._-]+\//m },
];

function scanFiles(files, patterns, { binary = false } = {}) {
  const hits = [];
  for (const file of files) {
    const buffer = fs.readFileSync(abs(file));
    if (!binary && buffer.includes(0)) continue;
    const text = buffer.toString('utf8');
    for (const { name, pattern } of patterns) {
      if (pattern.test(text)) hits.push(`${file}: ${name}`);
    }
  }
  return hits;
}

test('candidate files contain no credential-like values or private local paths', () => {
  assert.deepEqual(scanFiles(candidateFiles(), SECRET_PATTERNS), []);
  const projectFiles = candidateFiles().filter((file) => !file.startsWith('agent/narraleaf-skills/'));
  assert.deepEqual(scanFiles(projectFiles, PERSONAL_PATH_PATTERNS), []);
});

test('the CI workflow and merge ownership files exist', () => {
  const workflow = readText('.github/workflows/ci.yml');
  assert.match(workflow, /pull_request:/);
  assert.match(workflow, /push:/);
  assert.match(workflow, /npm test/);
  assert.match(workflow, /node-version:\s*22/);
  assert.match(readText('.github/CODEOWNERS'), /@yukitakasama/);
  assert.ok(exists('.github/pull_request_template.md'));
});
