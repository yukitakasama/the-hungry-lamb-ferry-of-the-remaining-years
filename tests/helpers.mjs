import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

export function abs(relativePath) {
  return path.join(root, ...relativePath.split('/'));
}

export function exists(relativePath) {
  return fs.existsSync(abs(relativePath));
}

export function readText(relativePath) {
  return fs.readFileSync(abs(relativePath), 'utf8');
}

export function readJson(relativePath) {
  return JSON.parse(readText(relativePath));
}

export function sha256(buffer) {
  return createHash('sha256').update(buffer).digest('hex');
}

export function walkFiles(directory) {
  const files = [];
  for (const entry of fs.readdirSync(directory, { withFileTypes: true })) {
    const absolute = path.join(directory, entry.name);
    if (entry.isDirectory()) {
      files.push(...walkFiles(absolute));
    } else if (entry.isFile()) {
      files.push(absolute);
    } else {
      throw new Error(`Unsupported filesystem entry: ${absolute}`);
    }
  }
  return files;
}

export function git(args, { allowFailure = false } = {}) {
  const result = spawnSync('git', args, {
    cwd: root,
    encoding: 'utf8',
    maxBuffer: 32 * 1024 * 1024,
  });
  if (result.error) throw result.error;
  if (result.status !== 0 && !allowFailure) {
    throw new Error(`git ${args.join(' ')} failed (${result.status}): ${result.stderr}`);
  }
  return result;
}

function listFromGit(args) {
  return [...new Set(
    git(args).stdout
      .split('\0')
      .filter(Boolean)
      .filter((relativePath) => fs.existsSync(abs(relativePath))),
  )];
}

/** Files in the Git index (the state a commit or clean CI checkout contains). */
export function trackedFiles() {
  return listFromGit(['ls-files', '-z']);
}

/** Tracked plus untracked, non-ignored files: what a contributor could accidentally stage. */
export function candidateFiles() {
  return listFromGit(['ls-files', '-z', '--cached', '--others', '--exclude-standard']);
}

export function projectMarkdownFiles() {
  return candidateFiles()
    .filter((file) => file.endsWith('.md'))
    .filter((file) => !file.startsWith('agent/narraleaf-skills/'))
    .sort();
}

export function stripFencedCode(markdown) {
  let fenceCharacter = null;
  const kept = [];
  for (const line of markdown.split(/\r?\n/)) {
    const match = line.match(/^\s*(`{3,}|~{3,})/);
    if (match) {
      const character = match[1][0];
      if (fenceCharacter === null) fenceCharacter = character;
      else if (fenceCharacter === character) fenceCharacter = null;
      continue;
    }
    if (fenceCharacter === null) kept.push(line);
  }
  return kept.join('\n');
}

export function stripInlineCode(markdown) {
  return markdown.replace(/`[^`\n]*`/g, '');
}

export function formatNumber(value) {
  return Number(value).toLocaleString('en-US');
}
