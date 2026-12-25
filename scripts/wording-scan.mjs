#!/usr/bin/env node
/**
 * Public-wording check for the Rewuu Feedback Forms Haskell package.
 *
 * Public copy uses only Company "Rewuu", Product "Rewuu Feedback Forms" and
 * Category "AI customer feedback software". This script walks every text file
 * in the repository and fails on banned terminology, competitor names, or any
 * mention of backlinks, dofollow/nofollow, SEO, link building, rankings or
 * traffic.
 *
 * Usage: node scripts/wording-scan.mjs [--quiet]
 */

import { readdir, readFile } from 'node:fs/promises';
import { join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = fileURLToPath(new URL('..', import.meta.url));
const SKIP_DIRECTORIES = new Set(['node_modules', 'dist', 'dist-newstyle', '.git', 'data']);
const SKIP_FILES = new Set(['package-lock.json', 'scripts/wording-scan.mjs']);

// Built piece by piece so this file does not match itself.
const BANNED = [
  { label: 'interview', pattern: /\binterview(?:s|ed|ing|er|ers)?\b/i },
  { label: 'AI survey generator', pattern: new RegExp(`\\bAI\\s+${'survey'}\\s+generator\\b`, 'i') },
  { label: 'CSAT', pattern: /(?:^|[^a-z])csat(?:[^a-z]|$)/i },
  { label: 'NPS', pattern: /(?:^|[^a-z])nps(?:[^a-z]|$)/i },
  { label: 'ratings', pattern: /\bratings?\b/i },
  { label: 'feedback analytics', pattern: new RegExp(`\\bfeedback\\s+${'analytics'}\\b`, 'i') },
  { label: 'analytics', pattern: new RegExp(`\\b${'analytics'}\\b`, 'i') },
  { label: 'survey', pattern: new RegExp(`\\b${'survey'}s?\\b`, 'i') },
  {
    label: 'internal model or prompt details',
    pattern: /\b(?:llm|large language model|language model|prompt engineering|system prompt)\b/i,
  },
  { label: 'backlink talk', pattern: /\bbacklinks?\b/i },
  { label: 'dofollow talk', pattern: /\bdofollow\b/i },
  { label: 'nofollow talk', pattern: /\bnofollow\b/i },
  { label: 'SEO talk', pattern: /\bseo\b/i },
  { label: 'link building talk', pattern: /\blink[\s-]+building\b/i },
  { label: 'rankings talk', pattern: /\brankings?\b/i },
  { label: 'traffic talk', pattern: /\btraffic\b/i },
];

const COMPETITORS = [
  'typeform',
  'surveymonkey',
  'google forms',
  'jotform',
  'qualtrics',
  'delighted',
  'asknicely',
  'nicereply',
  'retently',
  'zonka',
  'formsort',
  'formspree',
];

const TEXT_EXTENSIONS = new Set([
  '.md',
  '.hs',
  '.cabal',
  '.ts',
  '.js',
  '.mjs',
  '.json',
  '.txt',
  '.yml',
  '.yaml',
  '.html',
  '.css',
]);

async function* walk(directory) {
  for (const entry of await readdir(directory, { withFileTypes: true })) {
    if (entry.name.startsWith('.') && entry.name !== '.github') continue;
    const full = join(directory, entry.name);
    const rel = relative(ROOT, full);
    if (entry.isDirectory()) {
      if (SKIP_DIRECTORIES.has(entry.name)) continue;
      yield* walk(full);
      continue;
    }
    if (SKIP_FILES.has(rel)) continue;
    const dot = entry.name.lastIndexOf('.');
    if (dot === -1) continue;
    const extension = entry.name.slice(dot);
    if (!TEXT_EXTENSIONS.has(extension)) continue;
    yield full;
  }
}

const findings = [];
for await (const file of walk(ROOT)) {
  let text;
  try {
    text = await readFile(file, 'utf8');
  } catch {
    continue;
  }
  const lines = text.split('\n');
  lines.forEach((line, index) => {
    for (const rule of BANNED) {
      if (rule.pattern.test(line)) {
        findings.push({
          file: relative(ROOT, file),
          line: index + 1,
          phrase: rule.label,
          text: line.trim().slice(0, 160),
        });
      }
    }
    for (const name of COMPETITORS) {
      const pattern = new RegExp(`\\b${name.replace(/\s+/g, '\\s+')}\\b`, 'i');
      if (pattern.test(line)) {
        findings.push({
          file: relative(ROOT, file),
          line: index + 1,
          phrase: `competitor name "${name}"`,
          text: line.trim().slice(0, 160),
        });
      }
    }
  });
}

if (findings.length === 0) {
  if (!process.argv.includes('--quiet')) {
    console.log('Wording check: clean. No banned phrases in public copy.');
  }
  process.exit(0);
}

console.error(`Wording check: ${findings.length} finding(s).`);
for (const finding of findings) {
  console.error(`  ${finding.file}:${finding.line}  [${finding.phrase}]  ${finding.text}`);
}
process.exit(1);
