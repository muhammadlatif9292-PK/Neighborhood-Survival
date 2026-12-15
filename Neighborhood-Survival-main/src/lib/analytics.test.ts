import test from 'node:test';
import assert from 'node:assert/strict';
import { INITIAL_STUDIO_STATE } from '../data/gameSeed';
import {
  computeStudioAnalytics,
  filterAssets,
  filterSystems,
  generateGameBibleMarkdown,
  getDecisionAnswerLabel,
  isDecisionResolved,
  nextAssetStatus,
  nextSystemStatus,
} from './analytics';

test('computes accurate baseline analytics from updated Hamad studio seed', () => {
  const stats = computeStudioAnalytics(INITIAL_STUDIO_STATE);
  assert.equal(stats.totalSystems, INITIAL_STUDIO_STATE.systems.length);
  assert.equal(stats.builtCount, 4);
  assert.equal(stats.inProgressCount, 3);
  assert.equal(stats.missingCount, 8);
  assert.equal(stats.decidedQuestionsCount, 3);
  assert.equal(stats.openQuestionsCount, 8);
  assert.equal(stats.decidedBeatsCount, 2);
  assert.equal(stats.totalBeatsCount, 7);
  assert.equal(stats.clearedAssetsCount, 2);
  assert.equal(stats.privateOnlyAssetsCount, 1);
  assert.ok(stats.overallCompletionPct > 0 && stats.overallCompletionPct < 100);
});

test('resolving an open decision updates analytics and markdown export with Hamad details', () => {
  const updated = {
    ...INITIAL_STUDIO_STATE,
    decisions: INITIAL_STUDIO_STATE.decisions.map((d) =>
      d.id === 'dec-title' ? { ...d, selectedOptionId: 'opt-title-1' } : d
    ),
  };

  const titleDecision = updated.decisions.find((d) => d.id === 'dec-title')!;
  assert.equal(isDecisionResolved(titleDecision), true);
  assert.equal(getDecisionAnswerLabel(titleDecision), 'Before the Next Fajr');

  const stats = computeStudioAnalytics(updated);
  assert.equal(stats.decidedQuestionsCount, 4);
  assert.equal(stats.openQuestionsCount, 7);

  const md = generateGameBibleMarkdown(updated);
  assert.ok(md.includes('# Before the Next Fajr — Studio Plan Snapshot'));
  assert.ok(md.includes('Muhammad Hamad Latif'));
  assert.ok(md.includes('Hollow steel pipe'));
  assert.ok(md.includes('[DECIDED] Title (Working Game Title): Before the Next Fajr'));
  assert.ok(md.includes('[PARKED] S13 (Exact Ending Feeling): Not decided yet'));
});

test('custom answer overrides option selection cleanly', () => {
  const titleDec = INITIAL_STUDIO_STATE.decisions.find((d) => d.id === 'dec-title')!;
  const decision = {
    ...titleDec,
    selectedOptionId: 'opt-title-2',
    customAnswer: 'Dawn on Brick Lane',
  };
  assert.equal(isDecisionResolved(decision), true);
  assert.equal(getDecisionAnswerLabel(decision), 'Dawn on Brick Lane');
});

test('filtering systems and assets narrows lists properly', () => {
  const built = filterSystems(INITIAL_STUDIO_STATE.systems, 'built', 'All', '');
  assert.equal(built.length, 4);

  const searchHit = filterSystems(INITIAL_STUDIO_STATE.systems, 'all', 'All', 'revolver');
  assert.equal(searchHit.length, 1);
  assert.equal(searchHit[0].id, 'sys-revolver-pipe');

  const recordings = filterAssets(INITIAL_STUDIO_STATE.assets, 'recording', 'All');
  assert.equal(recordings.length, 2);
});

test('status cycling transitions smoothly across states', () => {
  assert.deepEqual(nextSystemStatus('missing'), { status: 'in_progress', progress: 45 });
  assert.deepEqual(nextSystemStatus('in_progress'), { status: 'built', progress: 100 });
  assert.deepEqual(nextSystemStatus('built'), { status: 'missing', progress: 0 });

  assert.equal(nextAssetStatus('needed'), 'recording');
  assert.equal(nextAssetStatus('recording'), 'cleared');
  assert.equal(nextAssetStatus('private_only'), 'cleared');
  assert.equal(nextAssetStatus('cleared'), 'needed');
});
